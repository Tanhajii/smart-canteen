import { initializeApp } from "firebase/app";
import { getFirestore } from "firebase/firestore";
import { getAuth } from "firebase/auth";
import { getStorage } from "firebase/storage";

const firebaseConfig = {
  apiKey: "AIzaSyDBxZ9keewoDL1i_QaIRnytzBq2YfFmSjE",
  authDomain: "smart-canteen-system-d961d.firebaseapp.com",
  projectId: "smart-canteen-system-d961d",
  storageBucket: "smart-canteen-system-d961d.firebasestorage.app",
  messagingSenderId: "258130479865",
  appId: "1:258130479865:web:8e3d36b47c0d489e832d19" // Manually reconstructed or placeholder for auth check
};

const app = initializeApp(firebaseConfig);
export const db = getFirestore(app);
export const auth = getAuth(app);
export const storage = getStorage(app);
export default app;
