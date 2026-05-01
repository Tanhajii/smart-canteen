const functions = require('firebase-functions');
const admin = require('firebase-admin');
const Razorpay = require('razorpay');
const crypto = require('crypto');

const { defineString, defineSecret } = require('firebase-functions/params');

admin.initializeApp();
const db = admin.firestore();

// Define Parameters (Modern Replacement for functions.config)
const razorpayKeyId = defineString('RAZORPAY_KEY_ID', { default: 'rzp_test_Sf2IpIwdLEAZZv' });
const razorpaySecret = defineSecret('RAZORPAY_SECRET');

const razorpay = new Razorpay({
  key_id: razorpayKeyId.value(),
  key_secret: razorpaySecret.value(),
});

// 1. Auth Trigger: Initialize user profile
exports.createUserProfile = functions.auth.user().onCreate(async (user) => {
  return db.collection('users').doc(user.uid).set({
    userId: user.uid,
    name: user.displayName || 'Student',
    email: user.email,
    rewardPoints: 0,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  });
});

// 2. Scheduled Function: Seed Daily Slots
// Run once daily at midnight
exports.seedDailySlots = functions.pubsub.schedule('0 0 * * *').onRun(async (context) => {
  const configDoc = await db.collection('settings').doc('system_config').get();
  const config = configDoc.exists ? configDoc.data() : {
    slotStartHour: 8,
    slotEndHour: 20,
    slotDurationMinutes: 10,
    maxOrdersPerSlot: 20,
    daysToGenerateSlots: 7
  };

  const batch = db.batch();
  const now = new Date();
  
  for (let d = 0; d < config.daysToGenerateSlots; d++) {
    const date = new Date(now);
    date.setDate(date.getDate() + d);
    date.setHours(config.slotStartHour, 0, 0, 0);
    
    const endDate = new Date(date);
    endDate.setHours(config.slotEndHour, 0, 0, 0);
    
    while (date < endDate) {
      const slotTime = admin.firestore.Timestamp.fromDate(new Date(date));
      const slotId = `slot_${slotTime.seconds}`;
      const slotRef = db.collection('pickup_slots').doc(slotId);
      
      batch.set(slotRef, {
        slotId: slotId,
        slotTime: slotTime,
        maxOrders: config.maxOrdersPerSlot,
        currentOrders: 0,
        reservedOrders: 0,
        isActive: true
      }, { merge: true });
      
      date.setMinutes(date.getMinutes() + config.slotDurationMinutes);
    }
  }
  
  await batch.commit();
  console.log('Slots seeded successfully');
});

// 3. Callable Function: Validate and Create Order
exports.validateAndCreateOrder = functions.https.onCall(async (data, context) => {
  if (!context.auth) throw new functions.https.HttpsError('unauthenticated', 'Login required');
  
  const { items, totalAmount, pickupSlotTime, slotId } = data;
  const userId = context.auth.uid;
  const now = new Date();

  // Load config
  const configDoc = await db.collection('settings').doc('system_config').get();
  const config = configDoc.data();
  const minLeadTime = config.minLeadTimeMinutes || 15;
  const cancelWindow = config.cancelWindowMinutes || 5;

  // 1. Validate Lead Time
  const slotDate = new Date(pickupSlotTime);
  const diffMinutes = (slotDate - now) / (1000 * 60);
  if (diffMinutes < minLeadTime) {
    throw new functions.https.HttpsError('failed-precondition', 'Please select a later pickup slot');
  }

  // 2. Process Atomic Order Creation
  try {
    const result = await db.runTransaction(async (t) => {
      // Check for active order
      const activeOrders = await t.get(db.collection('orders')
        .where('userId', isEqualTo: userId)
        .where('status', 'in', ['placed', 'paid', 'preparing']));
      
      if (!activeOrders.empty) {
        throw new functions.https.HttpsError('already-exists', 'Complete existing order first');
      }

      // Check slot capacity
      const slotRef = db.collection('pickup_slots').doc(slotId);
      const slotDoc = await t.get(slotRef);
      if (!slotDoc.exists) throw new functions.https.HttpsError('not-found', 'Slot not found');
      
      const slotData = slotDoc.data();
      if ((slotData.currentOrders + slotData.reservedOrders) >= slotData.maxOrders) {
        throw new functions.https.HttpsError('resource-exhausted', 'Slot is full');
      }

      // Create Order
      const orderRef = db.collection('orders').doc();
      const cancelAllowedTill = new Date(now.getTime() + cancelWindow * 60000);
      
      // Create Razorpay Order
      const rzpOrder = await razorpay.orders.create({
        amount: totalAmount * 100, // in paise
        currency: 'INR',
        receipt: orderRef.id,
      });

      const newOrder = {
        orderId: orderRef.id,
        userId: userId,
        items: items,
        totalAmount: totalAmount,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        cancelAllowedTill: admin.firestore.Timestamp.fromDate(cancelAllowedTill),
        pickupSlotTime: admin.firestore.Timestamp.fromDate(slotDate),
        slotId: slotId,
        status: 'placed',
        paymentStatus: 'pending',
        rzpOrderId: rzpOrder.id
      };

      t.set(orderRef, newOrder);
      t.update(slotRef, { reservedOrders: admin.firestore.FieldValue.increment(1) });

      return { docId: orderRef.id, rzpOrderId: rzpOrder.id };
    });

    return { success: true, ...result };
  } catch (error) {
    console.error('Order creation failed:', error);
    throw error;
  }
});

// 4. Callable Function: Verify Payment
exports.verifyPayment = functions.https.onCall(async (data, context) => {
  const { paymentId, rzpOrderId, signature, orderId } = data;
  
  const secret = razorpaySecret.value();
  const generated_signature = crypto
    .createHmac('sha256', secret)
    .update(rzpOrderId + "|" + paymentId)
    .digest('hex');

  if (generated_signature === signature) {
    const orderRef = db.collection('orders').doc(orderId);
    const orderDoc = await orderRef.get();
    const orderData = orderDoc.data();

    await db.runTransaction(async (t) => {
      t.update(orderRef, {
        paymentStatus: 'paid',
        status: 'paid',
        paymentId: paymentId
      });
      
      const slotRef = db.collection('pickup_slots').doc(orderData.slotId);
      t.update(slotRef, {
        reservedOrders: admin.firestore.FieldValue.increment(-1),
        currentOrders: admin.firestore.FieldValue.increment(1)
      });
    });
    return { success: true };
  } else {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid signature');
  }
});

// 5. Scheduled Function: Cleanup Pending Payments
exports.cleanupPendingPayments = functions.pubsub.schedule('every 1 minutes').onRun(async (context) => {
  const configDoc = await db.collection('settings').doc('system_config').get();
  const timeout = configDoc.exists ? configDoc.data().paymentTimeoutMinutes : 5;
  
  const threshold = new Date(Date.now() - timeout * 60000);
  const pendingOrders = await db.collection('orders')
    .where('paymentStatus', '==', 'pending')
    .where('createdAt', '<', admin.firestore.Timestamp.fromDate(threshold))
    .get();

  const batch = db.batch();
  for (const doc of pendingOrders.docs) {
    const data = doc.data();
    batch.update(doc.ref, { status: 'cancelled', paymentStatus: 'failed' });
    batch.update(db.collection('pickup_slots').doc(data.slotId), {
      reservedOrders: admin.firestore.FieldValue.increment(-1)
    });
  }
  
  await batch.commit();
});

// 6. Callable Function: Cancel Order Internal
exports.cancelOrderInternal = functions.https.onCall(async (data, context) => {
  const { orderId } = data;
  const orderRef = db.collection('orders').doc(orderId);
  
  return await db.runTransaction(async (t) => {
    const doc = await t.get(orderRef);
    if (!doc.exists) throw new functions.https.HttpsError('not-found', 'Order not found');
    
    const order = doc.data();
    const now = admin.firestore.Timestamp.now();
    
    if (now.toMillis() > order.cancelAllowedTill.toMillis()) {
      throw new functions.https.HttpsError('failed-precondition', 'Cancellation window closed');
    }

    t.update(orderRef, { status: 'cancelled' });
    t.update(db.collection('pickup_slots').doc(order.slotId), {
      currentOrders: admin.firestore.FieldValue.increment(-1)
    });

    if (order.paymentStatus === 'paid') {
      // Trigger Refund
      try {
        await razorpay.payments.refund(order.paymentId, {
          amount: order.totalAmount * 100,
          notes: { reason: 'User cancelled within window' }
        });
        t.update(orderRef, { refundStatus: 'completed', paymentStatus: 'refunded' });
      } catch (err) {
        console.error('Refund failed:', err);
        t.update(orderRef, { refundStatus: 'failed' });
      }
    }
    
    return { success: true };
  });
});
