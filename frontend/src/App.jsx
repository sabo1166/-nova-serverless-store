import React, { useCallback, useEffect, useState } from "react";
import { api } from "./api.js";
import { confirmSignUp, currentToken, signIn, signOut, signUp } from "./auth.js";

const money = (n) => `$${Number(n).toFixed(2)}`;

function AuthForm({ onSignedIn }) {
  const [mode, setMode] = useState("login"); // login | signup | confirm
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(e) {
    e.preventDefault();
    setError("");
    setBusy(true);
    try {
      if (mode === "signup") {
        await signUp(email, password);
        setMode("confirm");
      } else if (mode === "confirm") {
        await confirmSignUp(email, code);
        await signIn(email, password);
        onSignedIn();
      } else {
        await signIn(email, password);
        onSignedIn();
      }
    } catch (err) {
      setError(err.message || "Something went wrong");
    } finally {
      setBusy(false);
    }
  }

  return (
    <form className="card auth" onSubmit={submit}>
      <h2>{mode === "signup" ? "Create account" : mode === "confirm" ? "Verify email" : "Sign in"}</h2>
      <input type="email" placeholder="Email" value={email} onChange={(e) => setEmail(e.target.value)} required />
      {mode !== "confirm" ? (
        <input
          type="password"
          placeholder="Password (min 12 chars)"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          required
        />
      ) : (
        <input placeholder="Code from your email" value={code} onChange={(e) => setCode(e.target.value)} required />
      )}
      {error && <p className="error">{error}</p>}
      <button disabled={busy}>{busy ? "Please wait…" : mode === "signup" ? "Sign up" : mode === "confirm" ? "Confirm" : "Sign in"}</button>
      {mode === "login" && (
        <a href="#" onClick={(e) => (e.preventDefault(), setMode("signup"))}>No account? Sign up</a>
      )}
      {mode === "signup" && (
        <a href="#" onClick={(e) => (e.preventDefault(), setMode("login"))}>Have an account? Sign in</a>
      )}
    </form>
  );
}

export default function App() {
  const [signedIn, setSignedIn] = useState(false);
  const [showAuth, setShowAuth] = useState(false);
  const [products, setProducts] = useState([]);
  const [cart, setCart] = useState([]);
  const [orders, setOrders] = useState([]);
  const [message, setMessage] = useState("");

  const run = useCallback(async (fn) => {
    setMessage("");
    try {
      await fn();
    } catch (err) {
      setMessage(err.message);
    }
  }, []);

  const loadPrivate = useCallback(
    () =>
      run(async () => {
        const [c, o] = await Promise.all([api.cart(), api.orders()]);
        setCart(c);
        setOrders(o);
      }),
    [run]
  );

  useEffect(() => {
    run(async () => setProducts(await api.products()));
    currentToken().then((t) => setSignedIn(Boolean(t)));
  }, [run]);

  useEffect(() => {
    if (signedIn) loadPrivate();
  }, [signedIn, loadPrivate]);

  const byId = Object.fromEntries(products.map((p) => [p.id, p]));
  const cartTotal = cart.reduce((sum, i) => sum + (byId[i.product_id]?.price ?? 0) * i.quantity, 0);

  function addToCart(product) {
    if (!signedIn) return setShowAuth(true);
    const existing = cart.find((i) => i.product_id === product.id);
    run(async () => {
      await api.setCartItem(product.id, (existing?.quantity ?? 0) + 1);
      setCart(await api.cart());
    });
  }

  function removeFromCart(id) {
    run(async () => {
      await api.removeCartItem(id);
      setCart(await api.cart());
    });
  }

  function checkout() {
    run(async () => {
      const order = await api.checkout();
      setMessage(`Order ${order.order_id.slice(0, 8)} placed — total ${money(order.total)}`);
      await loadPrivate();
    });
  }

  function logout() {
    signOut();
    setSignedIn(false);
    setCart([]);
    setOrders([]);
  }

  return (
    <div className="app">
      <header>
        <h1>Nova Store</h1>
        {signedIn ? <button onClick={logout}>Sign out</button> : <button onClick={() => setShowAuth(true)}>Sign in</button>}
      </header>

      {message && <p className="notice">{message}</p>}

      {showAuth && !signedIn && (
        <AuthForm
          onSignedIn={() => {
            setSignedIn(true);
            setShowAuth(false);
          }}
        />
      )}

      <section>
        <h2>Products</h2>
        <div className="grid">
          {products.map((p) => (
            <div className="card" key={p.id}>
              <h3>{p.name}</h3>
              <p>{p.description}</p>
              <strong>{money(p.price)}</strong>
              <button onClick={() => addToCart(p)}>Add to cart</button>
            </div>
          ))}
        </div>
      </section>

      {signedIn && (
        <>
          <section>
            <h2>Your cart</h2>
            {cart.length === 0 ? (
              <p>Your cart is empty.</p>
            ) : (
              <>
                <ul className="list">
                  {cart.map((i) => (
                    <li key={i.product_id}>
                      {byId[i.product_id]?.name ?? i.product_id} × {i.quantity}
                      <button onClick={() => removeFromCart(i.product_id)}>Remove</button>
                    </li>
                  ))}
                </ul>
                <p>
                  Total: <strong>{money(cartTotal)}</strong>
                </p>
                <button onClick={checkout}>Checkout</button>
              </>
            )}
          </section>

          <section>
            <h2>Your orders</h2>
            {orders.length === 0 ? (
              <p>No orders yet.</p>
            ) : (
              <ul className="list">
                {orders.map((o) => (
                  <li key={o.order_id}>
                    #{o.order_id.slice(0, 8)} — {money(o.total)} — <span className={`status ${o.status}`}>{o.status}</span>
                  </li>
                ))}
              </ul>
            )}
            <button onClick={loadPrivate}>Refresh</button>
          </section>
        </>
      )}
    </div>
  );
}
