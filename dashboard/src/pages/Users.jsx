import React, { useState, useEffect } from 'react';
import { db } from '../firebase';
import { collection, onSnapshot, query, updateDoc, doc } from 'firebase/firestore';
import { auth } from '../firebase';
import { reauthenticateWithCredential, EmailAuthProvider } from 'firebase/auth';
import { Users as UsersIcon, Star, Phone, Mail, Search, Loader2, Lock, IndianRupee, X, Check } from 'lucide-react';

const Users = () => {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');
  
  // Modal State
  const [modalOpen, setModalOpen] = useState(false);
  const [selectedUser, setSelectedUser] = useState(null);
  const [amount, setAmount] = useState('');
  const [password, setPassword] = useState('');
  const [verifying, setVerifying] = useState(false);
  const [modalError, setModalError] = useState('');
  const [success, setSuccess] = useState(false);

  useEffect(() => {
    const q = query(collection(db, 'users'));
    const unsubscribe = onSnapshot(q, (snapshot) => {
      setUsers(snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() })));
      setLoading(false);
    }, (error) => {
      console.error("Menu fetch error:", error);
      setLoading(false);
    });
    return () => unsubscribe();
  }, []);

  const filteredUsers = users.filter(user => 
    user.name?.toLowerCase().includes(searchTerm.toLowerCase()) ||
    user.email?.toLowerCase().includes(searchTerm.toLowerCase())
  );

  if (loading) return <div className="flex h-screen items-center justify-center"><Loader2 className="animate-spin text-primary" /></div>;

  return (
    <div className="p-8">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-6 mb-10">
        <h1 className="text-3xl font-black text-gray-800 flex items-center gap-3">
          <div className="bg-primary p-2 rounded-2xl text-white shadow-lg shadow-orange-100"><UsersIcon /></div>
          User Management
        </h1>
        <div className="relative flex-1 max-w-md">
          <Search className="absolute left-5 top-1/2 -translate-y-1/2 text-gray-400 w-5 h-5" />
          <input 
            type="text" placeholder="Search by name or email..." 
            className="w-full pl-14 pr-6 py-4 bg-white border-transparent rounded-2xl shadow-sm focus:ring-2 focus:ring-primary focus:outline-none font-bold text-gray-600"
            value={searchTerm} onChange={e => setSearchTerm(e.target.value)}
          />
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        {filteredUsers.map(user => (
          <div key={user.id} className="bg-white rounded-[40px] p-8 shadow-sm border border-gray-50 flex flex-col items-center group hover:shadow-xl transition-all duration-500">
            <div className="relative mb-6">
              <div className="w-24 h-24 rounded-full bg-orange-50 flex items-center justify-center text-primary border-4 border-white shadow-lg overflow-hidden">
                {user.profilePic ? <img src={user.profilePic} alt="Profile" className="w-full h-full object-cover" /> : <UsersIcon size={40} />}
              </div>
              <div className="absolute -bottom-2 -right-2 bg-white p-2 rounded-xl shadow-md border border-gray-50">
                 <div className="bg-green-500 w-3 h-3 rounded-full"></div>
              </div>
            </div>

            <h3 className="text-xl font-black text-gray-800 mb-1">{user.name || 'Anonymous User'}</h3>
            <p className="text-sm font-bold text-gray-400 mb-6 lowercase">{user.email}</p>

            <div className="w-full space-y-4 mb-2">
               <div className="flex items-center justify-between bg-orange-50 p-6 rounded-[30px] border border-orange-100">
                  <div className="flex items-center gap-4">
                    <Star className="text-primary w-6 h-6" />
                    <div className="flex flex-col">
                      <span className="text-[10px] font-black text-primary uppercase tracking-widest">Reward Points</span>
                      <span className="text-2xl font-black text-primary leading-tight">{user.rewardPoints || 0}</span>
                    </div>
                  </div>
               </div>

               <div className="flex items-center justify-between bg-green-50 p-6 rounded-[30px] border border-green-100 group">
                  <div className="flex items-center gap-4">
                    <div className="bg-green-500 p-2 rounded-xl text-white shadow-sm">
                      <UsersIcon size={20} />
                    </div>
                    <div className="flex flex-col">
                      <span className="text-[10px] font-black text-green-600 uppercase tracking-widest">Wallet Balance</span>
                      <span className="text-2xl font-black text-green-700 leading-tight">₹{user.walletBalance?.toFixed(2) || '0.00'}</span>
                    </div>
                  </div>
                   <button 
                    onClick={() => {
                      setSelectedUser(user);
                      setAmount('');
                      setPassword('');
                      setModalError('');
                      setSuccess(false);
                      setModalOpen(true);
                    }}
                    className="bg-white p-2 rounded-xl text-green-600 shadow-sm border border-green-100 hover:bg-green-600 hover:text-white transition-all transform active:scale-95"
                  >
                    + Add
                  </button>
               </div>
            </div>
          </div>
        ))}
      </div>

      {/* Top-up Modal */}
      {modalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-300">
           <div className="bg-white w-full max-w-md rounded-[40px] p-8 shadow-2xl animate-in zoom-in-95 duration-300 relative overflow-hidden">
              {/* Header */}
              <div className="flex justify-between items-start mb-8">
                <div>
                   <h2 className="text-2xl font-black text-gray-800">Secure Top-up</h2>
                   <p className="text-gray-400 font-bold text-sm">Add funds to {selectedUser?.name}'s wallet</p>
                </div>
                <button onClick={() => setModalOpen(false)} className="p-2 hover:bg-gray-100 rounded-2xl transition-colors">
                  <X />
                </button>
              </div>

              {success ? (
                <div className="py-10 text-center animate-in zoom-in duration-500">
                   <div className="w-20 h-20 bg-green-100 text-green-600 rounded-full flex items-center justify-center mx-auto mb-6 shadow-lg shadow-green-100">
                      <Check size={40} strokeWidth={3} />
                   </div>
                   <h3 className="text-2xl font-black text-gray-800 mb-2">Success!</h3>
                   <p className="text-gray-500 font-bold">₹{amount} added successfully.</p>
                   <button 
                    onClick={() => setModalOpen(false)}
                    className="mt-8 px-10 py-4 bg-gray-900 text-white rounded-2xl font-black hover:bg-black transition-all"
                   >
                     Done
                   </button>
                </div>
              ) : (
                <div className="space-y-6">
                  {modalError && (
                    <div className="bg-red-50 text-red-500 p-4 rounded-2xl text-xs font-bold border border-red-100 flex items-center gap-2">
                       <Lock size={14} /> {modalError}
                    </div>
                  )}

                  <div className="space-y-2">
                    <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest ml-2">Amount (₹)</label>
                    <div className="relative">
                      <IndianRupee className="absolute left-4 top-1/2 -translate-y-1/2 text-gray-400 w-5 h-5" />
                      <input 
                        type="number" 
                        value={amount}
                        onChange={(e) => setAmount(e.target.value)}
                        placeholder="e.g. 50"
                        className="w-full pl-12 pr-6 py-4 bg-gray-50 rounded-2xl border-2 border-transparent focus:border-primary focus:bg-white transition-all font-bold text-xl outline-none"
                      />
                    </div>
                  </div>

                  <div className="space-y-2">
                    <label className="text-[10px] font-black text-gray-400 uppercase tracking-widest ml-2">Confirm Admin Password</label>
                    <div className="relative">
                      <Lock className="absolute left-4 top-1/2 -translate-y-1/2 text-gray-400 w-5 h-5" />
                      <input 
                        type="password" 
                        value={password}
                        onChange={(e) => setPassword(e.target.value)}
                        placeholder="••••••••"
                        autoComplete="new-password"
                        className="w-full pl-12 pr-6 py-4 bg-gray-50 rounded-2xl border-2 border-transparent focus:border-primary focus:bg-white transition-all font-bold text-xl outline-none"
                      />
                    </div>
                  </div>

                  <button 
                    disabled={verifying || !amount || !password}
                    onClick={async () => {
                      setVerifying(true);
                      setModalError('');
                      try {
                        // 1. Verify Password via Re-authentication
                        const credential = EmailAuthProvider.credential(auth.currentUser.email, password);
                        await reauthenticateWithCredential(auth.currentUser, credential);
                        
                        // 2. Perform Update
                        const userRef = doc(db, 'users', selectedUser.id);
                        await updateDoc(userRef, { 
                          walletBalance: (selectedUser.walletBalance || 0) + parseFloat(amount) 
                        });
                        
                        setSuccess(true);
                      } catch (e) {
                        console.error(e);
                        setModalError(e.code === 'auth/wrong-password' ? 'Incorrect admin password' : 'Verification failed. Try again.');
                      } finally {
                        setVerifying(false);
                      }
                    }}
                    className="w-full py-5 bg-primary text-white rounded-3xl font-black text-lg shadow-xl shadow-orange-100 hover:bg-orange-600 transition-all disabled:opacity-50 flex items-center justify-center gap-3"
                  >
                    {verifying ? (
                      <Loader2 className="animate-spin" />
                    ) : (
                      <>Verify & Top-up</>
                    )}
                  </button>
                </div>
              )}
           </div>
        </div>
      )}
    </div>
  );
};

export default Users;
