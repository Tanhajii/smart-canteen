import React, { useState, useEffect } from 'react';
import { auth, db } from '../firebase';
import { updatePassword, reauthenticateWithCredential, EmailAuthProvider } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { User, Lock, Mail, Shield, Loader2, Key } from 'lucide-react';

function Profile() {
  const [adminData, setAdminData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [updating, setUpdating] = useState(false);
  const [message, setMessage] = useState({ text: '', type: '' });
  
  const [passwords, setPasswords] = useState({
    current: '',
    new: ''
  });

  useEffect(() => {
    const fetchAdminData = async () => {
      const user = auth.currentUser;
      if (user) {
        const docRef = doc(db, 'users', user.uid);
        const docSnap = await getDoc(docRef);
        if (docSnap.exists()) {
          setAdminData(docSnap.data());
        }
      }
      setLoading(false);
    };
    fetchAdminData();
  }, []);

  const handlePasswordChange = async (e) => {
    e.preventDefault();
    if (!passwords.current || !passwords.new) {
      setMessage({ text: 'Please fill all password fields.', type: 'error' });
      return;
    }

    setUpdating(true);
    setMessage({ text: '', type: '' });

    try {
      const user = auth.currentUser;
      const credential = EmailAuthProvider.credential(user.email, passwords.current);
      
      // Re-authenticate first
      await reauthenticateWithCredential(user, credential);
      
      // Update password
      await updatePassword(user, passwords.new);
      
      setMessage({ text: 'Password updated successfully!', type: 'success' });
      setPasswords({ current: '', new: '' });
    } catch (err) {
      setMessage({ text: err.message || 'Error updating password.', type: 'error' });
      console.error(err);
    } finally {
      setUpdating(false);
    }
  };

  if (loading) return <div className="flex h-screen items-center justify-center"><Loader2 className="animate-spin text-primary" /></div>;

  return (
    <div className="max-w-4xl mx-auto px-6 py-12 animate-in fade-in slide-in-from-bottom-4 duration-500">
      <div className="flex items-center gap-4 mb-10">
        <div className="bg-primary p-3 rounded-2xl text-white shadow-lg">
          <User size={32} />
        </div>
        <div>
          <h1 className="text-3xl font-black text-gray-800">Admin Profile</h1>
          <p className="text-gray-500 font-bold uppercase tracking-widest text-xs">Security & Account Settings</p>
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
        {/* Left Column: Info */}
        <div className="md:col-span-1 space-y-6">
          <div className="bg-white p-8 rounded-[40px] shadow-sm border border-gray-100 flex flex-col items-center text-center">
            <div className="w-24 h-24 bg-orange-50 rounded-full flex items-center justify-center text-primary mb-4 border-4 border-white shadow-md">
              <Shield size={48} />
            </div>
            <h3 className="text-xl font-black text-gray-800">{adminData?.name || 'Administrator'}</h3>
            <p className="text-sm font-bold text-gray-400 mb-6 uppercase tracking-wider">Role: Admin</p>
            
            <div className="w-full pt-6 border-t border-gray-50 flex items-center gap-3 text-left">
              <Mail className="text-gray-400 w-5 h-5 flex-shrink-0" />
              <div className="overflow-hidden">
                <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest">Email Address</p>
                <p className="text-sm font-bold text-gray-700 truncate">{auth.currentUser?.email}</p>
              </div>
            </div>
          </div>
        </div>

        {/* Right Column: Actions */}
        <div className="md:col-span-2 space-y-8">
          <div className="bg-white p-10 rounded-[40px] shadow-sm border border-gray-100">
            <h2 className="text-2xl font-black text-gray-800 mb-8 flex items-center gap-3">
              <Key className="text-primary w-6 h-6" />
              Change Password
            </h2>

            {message.text && (
              <div className={`mb-8 p-5 rounded-2xl text-sm font-bold border ${
                message.type === 'success' ? 'bg-green-50 text-green-600 border-green-100' : 'bg-red-50 text-red-500 border-red-100'
              }`}>
                {message.text}
              </div>
            )}

            <form onSubmit={handlePasswordChange} className="space-y-6">
              <div className="space-y-2">
                <label className="text-sm font-black text-gray-700 ml-1">Current Password</label>
                <div className="relative group">
                  <Lock className="absolute left-6 top-1/2 -translate-y-1/2 text-gray-400 w-5 h-5 group-focus-within:text-primary transition-colors" />
                  <input 
                    type="password" 
                    placeholder="Enter current password"
                    className="w-full pl-16 pr-8 py-5 bg-gray-50 border-transparent rounded-3xl focus:bg-white focus:ring-2 focus:ring-primary focus:outline-none font-bold text-gray-700 transition-all"
                    value={passwords.current}
                    onChange={e => setPasswords({...passwords, current: e.target.value})}
                    required
                  />
                </div>
              </div>

              <div className="space-y-2">
                <label className="text-sm font-black text-gray-700 ml-1">New Password</label>
                <div className="relative group">
                  <Key className="absolute left-6 top-1/2 -translate-y-1/2 text-gray-400 w-5 h-5 group-focus-within:text-primary transition-colors" />
                  <input 
                    type="password" 
                    placeholder="Enter new password"
                    className="w-full pl-16 pr-8 py-5 bg-gray-50 border-transparent rounded-3xl focus:bg-white focus:ring-2 focus:ring-primary focus:outline-none font-bold text-gray-700 transition-all"
                    value={passwords.new}
                    onChange={e => setPasswords({...passwords, new: e.target.value})}
                    required
                  />
                </div>
              </div>

              <button 
                type="submit" 
                disabled={updating}
                className="w-full bg-primary hover:bg-primary-dark py-6 rounded-3xl text-white font-black text-lg shadow-xl shadow-orange-100 transition-all transform active:scale-95 disabled:opacity-50 flex items-center justify-center gap-3"
              >
                {updating ? <><Loader2 className="animate-spin" /> UPDATING...</> : 'UPDATE PASSWORD'}
              </button>
            </form>
          </div>
        </div>
      </div>
    </div>
  );
}

export default Profile;
