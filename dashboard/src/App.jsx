import React, { useState, useEffect } from 'react';
import { Routes, Route, Link, Navigate } from 'react-router-dom';
import Orders from './pages/Orders';
import Menu from './pages/Menu';
import Users from './pages/Users';
import Login from './pages/Login';
import Signup from './pages/Signup';
import Profile from './pages/Profile';
import { ShoppingBag, Utensils, Users as UsersIcon, LogOut, User } from 'lucide-react';
import { auth } from './firebase';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import logo from './assets/logo/logo.png';

function App() {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, (currentUser) => {
      setUser(currentUser);
      setLoading(false);
    });
    return () => unsubscribe();
  }, []);

  const handleLogout = async () => {
    await signOut(auth);
  };

  if (loading) {
    return <div className="min-h-screen flex items-center justify-center">Loading...</div>;
  }

  if (!user) {
    return (
      <Routes>
        <Route path="/login" element={<Login />} />
        <Route path="/signup" element={<Signup />} />
        <Route path="*" element={<Navigate to="/login" />} />
      </Routes>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50 flex">
      {/* Simple Sidebar */}
      <div className="w-64 bg-white border-r border-gray-100 flex flex-col hidden md:flex">
        <div className="p-8 border-b border-gray-50 text-center">
          <img src={logo} alt="Logo" className="w-16 h-16 mx-auto mb-2" />
          <h1 className="text-xl font-black text-primary">
            Smart Canteen Admin
          </h1>
        </div>
        <nav className="flex-1 p-4 space-y-2">
          <Link to="/" className="flex items-center gap-3 px-4 py-3 rounded-xl font-bold text-gray-600 hover:bg-orange-50 hover:text-primary transition-all">
            <ShoppingBag className="w-5 h-5" /> Orders
          </Link>
          <Link to="/menu" className="flex items-center gap-3 px-4 py-3 rounded-xl font-bold text-gray-600 hover:bg-orange-50 hover:text-primary transition-all">
            <Utensils className="w-5 h-5" /> Menu
          </Link>
          <Link to="/users" className="flex items-center gap-3 px-4 py-3 rounded-xl font-bold text-gray-600 hover:bg-orange-50 hover:text-primary transition-all">
            <UsersIcon className="w-5 h-5" /> Users
          </Link>
          <Link to="/profile" className="flex items-center gap-3 px-4 py-3 rounded-xl font-bold text-gray-600 hover:bg-orange-50 hover:text-primary transition-all">
            <User className="w-5 h-5" /> Profile
          </Link>
        </nav>
        <div className="p-4 border-t border-gray-50">
          <button 
            onClick={handleLogout}
            className="w-full flex items-center gap-3 px-4 py-3 rounded-xl font-bold text-red-500 hover:bg-red-50 transition-all"
          >
            <LogOut className="w-5 h-5" /> Logout
          </button>
        </div>
      </div>

      <main className="flex-1 overflow-y-auto">
        {/* Mobile Header */}
        <div className="md:hidden bg-white p-4 flex justify-around border-b border-gray-100">
           <Link to="/" className="text-primary"><ShoppingBag /></Link>
           <Link to="/menu" className="text-gray-400"><Utensils /></Link>
           <Link to="/users" className="text-gray-400"><UsersIcon /></Link>
        </div>

        <Routes>
          <Route path="/" element={<Orders />} />
          <Route path="/menu" element={<Menu />} />
          <Route path="/users" element={<Users />} />
          <Route path="/profile" element={<Profile />} />
        </Routes>
      </main>
    </div>
  );
}

export default App;
