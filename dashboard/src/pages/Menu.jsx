import React, { useState, useEffect } from 'react';
import { db, storage } from '../firebase';
import { collection, onSnapshot, query, addDoc, updateDoc, deleteDoc, doc } from 'firebase/firestore';
import { ref, uploadBytes, getDownloadURL } from 'firebase/storage';
import { Utensils, Plus, Edit2, Trash2, Camera, Loader2, X } from 'lucide-react';

const Menu = () => {
  const [menuItems, setMenuItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [formData, setFormData] = useState({ name: '', price: '', category: 'breakfast', available: true, imageUrl: '' });
  const [imageFile, setImageFile] = useState(null);

  useEffect(() => {
    const q = query(collection(db, 'menu'));
    const unsubscribe = onSnapshot(q, (snapshot) => {
      const allItems = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      
      // Issue 8: Deduplicate Menu Items (Case-insensitive Name + Category)
      const uniqueMap = new Map();
      allItems.forEach(item => {
        const key = `${item.name?.toLowerCase()}_${item.category?.toLowerCase()}`;
        if (!uniqueMap.has(key)) {
          uniqueMap.set(key, item);
        }
      });
      
      setMenuItems(Array.from(uniqueMap.values()));
      setLoading(false);
    }, (error) => {
      console.error("Menu fetch error:", error);
      alert(`Menu Error: ${error.message} (Code: ${error.code})`);
      setLoading(false);
    });
    return () => unsubscribe();
  }, []);

  const handleImgChange = (e) => {
    if (e.target.files[0]) setImageFile(e.target.files[0]);
  };

  const handleSave = async (e) => {
    e.preventDefault();
    let imageUrl = formData.imageUrl;

    if (imageFile) {
      const storageRef = ref(storage, `menu/${Date.now()}_${imageFile.name}`);
      await uploadBytes(storageRef, imageFile);
      imageUrl = await getDownloadURL(storageRef);
    }

    const data = { ...formData, price: parseFloat(formData.price), imageUrl };

    if (editingItem) {
      await updateDoc(doc(db, 'menu', editingItem.id), data);
    } else {
      await addDoc(collection(db, 'menu'), data);
    }

    setIsModalOpen(false);
    setEditingItem(null);
    setFormData({ name: '', price: '', category: 'breakfast', available: true, imageUrl: '' });
    setImageFile(null);
  };

  const toggleAvailability = async (item) => {
    await updateDoc(doc(db, 'menu', item.id), { available: !item.available });
  };

  const deleteItem = async (id) => {
    if (window.confirm("Are you sure?")) {
      await deleteDoc(doc(db, 'menu', id));
    }
  };

  if (loading) return <div className="flex h-screen items-center justify-center"><Loader2 className="animate-spin text-primary" /></div>;

  return (
    <div className="p-8">
      <div className="flex justify-between items-center mb-8">
        <h1 className="text-3xl font-black text-gray-800 flex items-center gap-3">
          <div className="bg-primary p-2 rounded-2xl text-white"><Utensils /></div>
          Menu Management
        </h1>
        <button 
          onClick={() => { setEditingItem(null); setFormData({ name: '', price: '', category: 'breakfast', available: true, imageUrl: '' }); setIsModalOpen(true); }}
          className="bg-primary hover:bg-primary-dark text-white px-6 py-3 rounded-2xl font-bold flex items-center gap-2 shadow-lg shadow-orange-100 transition-all"
        >
          <Plus className="w-5 h-5" /> Add Item
        </button>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6">
        {menuItems.map(item => (
          <div key={item.id} className={`bg-white rounded-3xl overflow-hidden border shadow-sm transition-all ${item.available ? 'border-gray-50' : 'border-red-100 opacity-60'}`}>
            <div className="h-40 bg-gray-100 relative">
              {item.imageUrl ? <img src={item.imageUrl} className="w-full h-full object-cover" /> : <div className="w-full h-full flex items-center justify-center text-gray-300"><Utensils size={40} /></div>}
              <div className="absolute top-2 right-2 bg-white/90 px-2 py-1 rounded-lg text-xs font-black text-primary shadow-sm tracking-tight">₹{item.price}</div>
            </div>
            <div className="p-5">
              <h3 className="font-black text-gray-800 mb-1">{item.name}</h3>
              <p className="text-[10px] font-black text-gray-400 uppercase tracking-widest mb-4">{item.category}</p>
              
              <div className="flex items-center justify-between gap-2 border-t pt-4">
                <div className="flex items-center gap-2">
                  <button onClick={() => { setEditingItem(item); setFormData(item); setIsModalOpen(true); }} className="p-2 text-gray-400 hover:text-primary hover:bg-orange-50 rounded-lg transition-all"><Edit2 size={18} /></button>
                  <button onClick={() => deleteItem(item.id)} className="p-2 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-all"><Trash2 size={18} /></button>
                </div>
                <button 
                  onClick={() => toggleAvailability(item)}
                  className={`px-3 py-1.5 rounded-lg text-[10px] font-black uppercase transition-all ${item.available ? 'bg-green-100 text-green-700' : 'bg-red-100 text-red-700'}`}
                >
                  {item.available ? 'Available' : 'Sold Out'}
                </button>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Simple Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 bg-black/50 backdrop-blur-sm z-50 flex items-center justify-center p-4">
          <div className="bg-white rounded-[40px] w-full max-w-md p-8 relative shadow-2xl">
            <button onClick={() => setIsModalOpen(false)} className="absolute top-6 right-6 text-gray-400 hover:text-gray-600"><X /></button>
            <h2 className="text-2xl font-black text-gray-800 mb-6">{editingItem ? 'Edit Item' : 'Add New Item'}</h2>
            <form onSubmit={handleSave} className="space-y-4">
              <input 
                type="text" placeholder="Item Name" required
                value={formData.name} onChange={e => setFormData({...formData, name: e.target.value})}
                className="w-full px-6 py-4 bg-gray-50 border-transparent rounded-2xl focus:bg-white focus:ring-2 focus:ring-primary focus:outline-none font-bold"
              />
              <div className="flex gap-4">
                <input 
                  type="number" placeholder="Price" required
                  value={formData.price} onChange={e => setFormData({...formData, price: e.target.value})}
                  className="flex-1 px-6 py-4 bg-gray-50 border-transparent rounded-2xl focus:bg-white focus:ring-2 focus:ring-primary focus:outline-none font-bold"
                />
                <select 
                  value={formData.category} onChange={e => setFormData({...formData, category: e.target.value})}
                  className="bg-gray-50 px-4 rounded-2xl font-bold focus:outline-none"
                >
                  <option value="breakfast">Breakfast</option>
                  <option value="lunch">Lunch</option>
                  <option value="snacks">Snacks</option>
                  <option value="drinks">Drinks</option>
                </select>
              </div>
              <div className="flex items-center gap-4 py-4 bg-gray-50 px-6 rounded-2xl border-2 border-dashed border-gray-200 group hover:border-primary transition-all relative">
                <Camera className="text-gray-400 group-hover:text-primary" />
                <span className="text-sm font-bold text-gray-500 overflow-hidden text-ellipsis whitespace-nowrap">{imageFile ? imageFile.name : 'Upload Food Photo'}</span>
                <input type="file" onChange={handleImgChange} className="absolute inset-0 opacity-0 cursor-pointer" />
              </div>
              <button type="submit" className="w-full bg-primary py-5 rounded-3xl text-white font-black text-lg hover:shadow-xl hover:shadow-orange-100 transition-all transform active:scale-95">
                SAVE ITEM
              </button>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default Menu;
