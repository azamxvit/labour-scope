import { createContext, useContext, useState, useEffect } from 'react';
import { authAPI } from '../services/api';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const token = localStorage.getItem('token');
    if (token) {
      authAPI.getMe()
        .then(res => {
          setUser(res.data);
        })
        .catch(() => {
          localStorage.removeItem('token');
          localStorage.removeItem('user');
        })
        .finally(() => setLoading(false));
    } else {
      setLoading(false);
    }
  }, []);

  const login = async (username, password) => {
    const res = await authAPI.login({ username, password });
    const token = res.data.access_token;
    if (!token) {
      throw new Error('No token received');
    }
    localStorage.setItem('token', token);

    // Small delay to ensure token is stored before next request
    await new Promise(resolve => setTimeout(resolve, 50));

    try {
      const me = await authAPI.getMe();
      setUser(me.data);
      localStorage.setItem('user', JSON.stringify(me.data));
      return me.data;
    } catch (err) {
      // If getMe fails, try using cached user data from the register response
      // or just set a minimal user object
      console.error('getMe failed after login:', err);

      // Try once more
      await new Promise(resolve => setTimeout(resolve, 200));
      try {
        const me2 = await authAPI.getMe();
        setUser(me2.data);
        localStorage.setItem('user', JSON.stringify(me2.data));
        return me2.data;
      } catch (err2) {
        console.error('getMe retry also failed:', err2);
        throw err2;
      }
    }
  };

  const register = async (data) => {
    await authAPI.register(data);
    return login(data.username, data.password);
  };

  const logout = () => {
    localStorage.removeItem('token');
    localStorage.removeItem('user');
    setUser(null);
  };

  return (
    <AuthContext.Provider value={{ user, loading, login, register, logout }}>
      {children}
    </AuthContext.Provider>
  );
}

export const useAuth = () => useContext(AuthContext);
