import React, { useState, useEffect } from 'react';
import { db, auth } from '../firebase';
import { collection, onSnapshot, query, orderBy, updateDoc, doc, increment, getDoc } from 'firebase/firestore';
import OrderCard from '../components/OrderCard';
import TopStats from '../components/TopStats';
import { ShoppingBag, Search, Loader2 } from 'lucide-react';

const Orders = () => {
  const [orders, setOrders] = useState([]);
  const [users, setUsers] = useState({}); // Map of userId -> name
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');

  useEffect(() => {
    if (!auth.currentUser) return;

    // 1. Listen to Users for name mapping
    const unsubscribeUsers = onSnapshot(collection(db, 'users'), (snapshot) => {
      const userMap = {};
      snapshot.docs.forEach(doc => {
        userMap[doc.id] = doc.data().name || 'Student';
      });
      setUsers(userMap);
    }, (error) => {
      console.error("Firestore error in Users List:", error);
    });

    // 2. Listen to Orders
    const q = query(collection(db, 'orders'), orderBy('createdAt', 'desc'));
    const unsubscribeOrders = onSnapshot(q, (snapshot) => {
      const ordersData = snapshot.docs.map(doc => {
        const data = doc.data();
        const date = data.createdAt?.toDate();
        return {
          id: doc.id,
          ...data,
          // Updated: Show both Date and Time
          displayTime: date ? `${date.toLocaleDateString()} ${date.toLocaleTimeString([], {hour: '2-digit', minute:'2-digit'})}` : 'Just now',
        };
      });
      setOrders(ordersData);
      setLoading(false);
    }, (error) => {
      console.error("Firestore error in Orders:", error);
      setLoading(false);
    });

    return () => {
      unsubscribeUsers();
      unsubscribeOrders();
    };
  }, []); // Run once on mount

  const handleStatusChange = async (orderId, newStatus) => {
    try {
      const orderRef = doc(db, 'orders', orderId);
      const orderSnap = await getDoc(orderRef);
      
      if (!orderSnap.exists()) return;
      const orderData = orderSnap.data();

      // Case 1: Status changed to completed
      if (newStatus === 'completed') {
        if (orderData.pointsAwarded) {
          await updateDoc(orderRef, { status: newStatus });
          return;
        }

        // Safer Calculation
        let totalItems = 0;
        if (orderData.items && Array.isArray(orderData.items)) {
          orderData.items.forEach(item => {
            const q = parseInt(item.quantity) || 1;
            totalItems += q;
          });
        }
        
        const pointsToAdd = totalItems * 10;
        
        if (pointsToAdd > 0 && orderData.userId) {
          try {
            const userRef = doc(db, 'users', orderData.userId);
            const userSnap = await getDoc(userRef);
            
            if (!userSnap.exists()) {
              await updateDoc(orderRef, { status: newStatus });
              return;
            }

            const userData = userSnap.data();
            const currentPoints = userData.rewardPoints || 0;
            const newPoints = currentPoints + pointsToAdd;

            // Manual update (same pattern as Wallet Top-ups in Users.jsx)
            await updateDoc(userRef, {
              rewardPoints: newPoints
            });
            
            await updateDoc(orderRef, { 
              status: newStatus,
              pointsAwarded: true 
            });
          } catch (e) {
            console.error("Point error:", e);
          }
        } else {
          await updateDoc(orderRef, { status: newStatus });
        }
      } else {
        await updateDoc(orderRef, { status: newStatus });
      }
    } catch (error) {
      console.error("Status error:", error);
    }
  };

  const filteredOrders = orders.filter(order => {
    const status = order.status?.toLowerCase();
    const userName = order.userName || users[order.userId] || 'Student';
    const matchesSearch = 
      userName.toLowerCase().includes(searchTerm.toLowerCase()) ||
      order.orderId?.toLowerCase().includes(searchTerm.toLowerCase()) ||
      order.id?.toLowerCase().includes(searchTerm.toLowerCase());
    
    // Only show Placed, Paid, Preparing, Completed, or Cancelled
    const isValidStatus = ['placed', 'paid', 'preparing', 'ready', 'completed', 'cancelled'].includes(status);
    
    return matchesSearch && isValidStatus;
  });

  const todayOrders = orders.filter(o => o.status !== 'cancelled').length; 
  const weeklyRevenue = orders.filter(o => o.status === 'completed').reduce((sum, o) => sum + (o.totalAmount || o.totalPrice || 0), 0);

  if (loading) {
    return (
      <div className="flex items-center justify-center h-screen text-primary">
        <Loader2 className="w-12 h-12 animate-spin" />
      </div>
    );
  }

  return (
    <div className="max-w-5xl mx-auto px-4 py-8 animate-in fade-in duration-500">
      <div className="flex items-center justify-between mb-8">
        <h1 className="text-4xl font-black text-gray-800 flex items-center gap-3">
          <div className="bg-primary p-2 rounded-2xl shadow-lg ring-4 ring-orange-100 text-white">
            <ShoppingBag className="w-8 h-8" />
          </div>
          Real-time Orders
        </h1>
      </div>

      <TopStats todayOrders={todayOrders} weeklyRevenue={weeklyRevenue} />

      <div className="relative mb-8 group">
        <Search className="absolute left-6 top-1/2 -translate-y-1/2 text-gray-400 w-6 h-6 group-focus-within:text-primary transition-colors" />
        <input 
          type="text" 
          placeholder="Search by Order ID or Email..." 
          className="w-full pl-16 pr-8 py-5 bg-white border-2 border-transparent rounded-3xl shadow-sm focus:border-primary focus:bg-white transition-all text-xl font-bold placeholder:text-gray-300 focus:outline-none focus:ring-4 focus:ring-orange-100"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
        {filteredOrders.map(order => (
          <OrderCard 
            key={order.id} 
            order={{...order, userName: order.userName || users[order.userId]}} 
            onStatusChange={(status) => handleStatusChange(order.id, status)} 
          />
        ))}
      </div>

      {filteredOrders.length === 0 && (
        <div className="text-center py-20 bg-white rounded-3xl border-2 border-dashed border-gray-200">
          <p className="text-2xl font-bold text-gray-400">No active orders.</p>
        </div>
      )}
    </div>
  );
};

export default Orders;
