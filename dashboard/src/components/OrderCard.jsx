import { ShoppingBag, Clock, Hash, Mail, Users as UsersIcon } from 'lucide-react';

const OrderCard = ({ order, onStatusChange }) => {
  const getStatusColor = (status) => {
    switch (status?.toLowerCase()) {
      case 'placed':
      case 'paid': return 'bg-yellow-100 text-yellow-700 border-yellow-200';
      case 'preparing': return 'bg-blue-100 text-blue-700 border-blue-200';
      case 'ready': return 'bg-purple-100 text-purple-700 border-purple-200';
      case 'completed': return 'bg-green-100 text-green-700 border-green-200';
      case 'cancelled':
      case 'failed':
      case 'expired': return 'bg-red-100 text-red-700 border-red-200';
      default: return 'bg-gray-100 text-gray-700 border-gray-200';
    }
  };

  const statuses = [
    { label: 'Placed', value: 'placed' },
    { label: 'Preparing', value: 'preparing' },
    { label: 'Completed', value: 'completed' },
  ];

  const isCancelled = order.status?.toLowerCase() === 'cancelled';

  return (
    <div className={`bg-white rounded-3xl p-6 shadow-sm border-2 transition-all relative overflow-hidden ${
      isCancelled ? 'border-red-200 bg-red-50/30' : 
      order.status?.toLowerCase() === 'placed' ? 'border-orange-100' : 'border-gray-50'
    }`}>
      {isCancelled && (
        <div className="absolute top-0 left-0 w-full bg-red-600 text-white text-center py-1.5 text-[10px] font-black uppercase tracking-[0.2em] shadow-md z-10 animate-pulse">
           ⚠️ Order Cancelled by Student
        </div>
      )}

      <div className={`flex justify-between items-start mb-6 ${isCancelled ? 'mt-6' : ''}`}>
        <div>
          <div className="flex items-center gap-1 text-gray-400 mb-1">
            <Hash className="w-4 h-4" />
            <span className="text-xs font-bold uppercase tracking-widest text-primary">#{order.orderId || order.id.slice(-6)}</span>
          </div>
          <h3 className={`text-xl font-black text-gray-800 flex items-center gap-2 ${isCancelled ? 'line-through text-gray-400' : ''}`}>
             <UsersIcon className="w-4 h-4 text-gray-400" /> {order.userName || 'Student'}
          </h3>
        </div>
        {!isCancelled ? (
          <select 
            value={order.status?.toLowerCase() || 'placed'} 
            onChange={(e) => onStatusChange(e.target.value)}
            className={`px-3 py-1 rounded-full text-[10px] font-black border uppercase tracking-widest focus:outline-none cursor-pointer ${getStatusColor(order.status)}`}
          >
            {statuses.map(s => (
              <option key={s.value} value={s.value}>{s.label}</option>
            ))}
          </select>
        ) : (
          <div className={`px-4 py-1.5 rounded-full text-[10px] font-black border uppercase tracking-widest ${getStatusColor('cancelled')}`}>
            Cancelled
          </div>
        )}
      </div>

      <div className="bg-gray-50 rounded-2xl p-4 mb-6">
        <p className="text-[10px] text-gray-400 font-black uppercase tracking-widest mb-3">Ordered Items</p>
        <ul className="space-y-2">
          {order.items?.map((item, idx) => (
            <li key={idx} className="text-sm font-bold text-gray-700 flex justify-between items-center">
              <div className="flex items-center gap-2">
                <span>{item.name} x {item.quantity}</span>
                {item.isReward && (
                  <span className="bg-orange-100 text-orange-600 text-[8px] px-1 rounded font-black">REWARD</span>
                )}
              </div>
              <span className="text-gray-400 text-xs">{item.isReward ? 'FREE' : `₹${item.price * item.quantity}`}</span>
            </li>
          ))}
        </ul>
      </div>

      <div className="grid grid-cols-2 gap-4 mb-4">
        <div>
          <p className="text-[10px] text-gray-400 font-black uppercase tracking-widest mb-1">Time</p>
          <p className="text-sm font-extrabold text-gray-800">{order.displayTime}</p>
        </div>
        <div>
          <p className="text-[10px] text-gray-400 font-black uppercase tracking-widest mb-1">Payment Method</p>
          <div className="flex items-center gap-2">
            <span className={`px-2 py-0.5 rounded-lg text-[10px] font-black uppercase tracking-tighter border ${
              order.paymentMethod === 'wallet' 
                ? 'bg-green-50 text-green-600 border-green-100' 
                : 'bg-blue-50 text-blue-600 border-blue-100'
            }`}>
              {order.paymentMethod || 'razorpay'}
            </span>
          </div>
        </div>
        <div className="text-right">
          <p className="text-[10px] text-gray-400 font-black uppercase tracking-widest mb-1">Total Amount</p>
          <p className="text-xl font-black text-gray-800">₹{order.totalAmount || order.totalPrice || 0}</p>
        </div>
      </div>

      {order.rewardUsed && (
        <div className="bg-orange-50 text-orange-600 p-2 rounded-xl text-[10px] font-bold text-center border border-orange-100 mb-2">
          Reward Points Used: {order.rewardPointsUsed}
        </div>
      )}
    </div>
  );
};

export default OrderCard;
