import React from 'react';

const TopStats = ({ todayOrders, weeklyRevenue }) => {
  return (
    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6 mb-10">
      <div className="bg-white p-8 rounded-[40px] shadow-sm border border-orange-50 group hover:shadow-xl transition-all duration-500">
        <p className="text-gray-400 font-black uppercase text-xs tracking-widest mb-2 group-hover:text-primary transition-colors">Today's Orders</p>
        <div className="flex items-baseline gap-2">
          <h2 className="text-6xl font-black text-gray-800 leading-none">{todayOrders}</h2>
          <span className="text-green-500 font-bold text-sm">+12%</span>
        </div>
      </div>
      <div className="bg-white p-8 rounded-[40px] shadow-sm border border-orange-50 group hover:shadow-xl transition-all duration-500">
        <p className="text-gray-400 font-black uppercase text-xs tracking-widest mb-2 group-hover:text-primary transition-colors">Weekly Revenue</p>
        <div className="flex items-baseline gap-2">
          <h2 className="text-6xl font-black text-gray-800 leading-none">₹{weeklyRevenue.toLocaleString('en-IN')}</h2>
          <span className="text-green-500 font-bold text-sm">+₹2,450</span>
        </div>
      </div>
      <div className="bg-white p-8 rounded-[40px] shadow-sm border border-orange-50 group hover:shadow-xl transition-all duration-500">
        <p className="text-gray-400 font-black uppercase text-xs tracking-widest mb-2 group-hover:text-primary transition-colors">Canteen Status</p>
        {(() => {
          const now = new Date();
          const hour = now.getHours();
          const mins = now.getMinutes();
          // Opens at 8:00 AM, Closes at 6:00 PM (18:00)
          const isOpen = hour >= 8 && hour < 18;
          return (
            <div className="flex items-center gap-3">
              <div className={`w-4 h-4 rounded-full animate-pulse ${isOpen ? 'bg-green-500 shadow-green-200' : 'bg-red-500 shadow-red-200'} shadow-lg`}></div>
              <h2 className={`text-5xl font-black leading-none ${isOpen ? 'text-green-600' : 'text-red-600'}`}>
                {isOpen ? 'OPEN' : 'CLOSED'}
              </h2>
            </div>
          );
        })()}
        <p className="text-[10px] font-bold text-gray-400 mt-2 uppercase tracking-tight">Ordering Hours: 08:00 - 18:00</p>
      </div>
    </div>
  );
};

export default TopStats;
