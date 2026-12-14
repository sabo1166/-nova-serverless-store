import React, { useCallback, useEffect, useMemo, useState } from "react";
import { api } from "./api.js";
import { confirmSignUp, currentToken, signIn, signOut, signUp } from "./auth.js";
import { CATEGORIES, categoryOf, iconFor, toneOf } from "./catalog.js";
import { ProductIcon, Ui } from "./Icons.jsx";

const money = (n) => `$${Number(n).toFixed(2)}`;
const MAX_QUANTITY = 99;

function Price({ value }) {
  const [dollars, cents] = Number(value).toFixed(2).split(".");
  return (
    <p className="price" aria-label={money(value)}>
      <sup>$</sup>
      <span>{dollars}</span>
      <sup>{cents}</sup>
    </p>
  );
}

// ---- Routing (hash based, works on CloudFront without extra rewrites) ----

function parseRoute() {
  const path = window.location.hash.replace(/^#\/?/, "");
  if (path === "cart" || path === "orders") return { view: path };
  if (CATEGORIES.some((c) => c.slug === path)) return { view: "shop", category: path };
  return { view: "shop", category: "all" };
}

function go(path) {
  window.location.hash = `/${path}`;
  window.scrollTo({ top: 0 });
}

// ---- Auth ----

function AuthModal({ onSignedIn, onClose }) {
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

  const title = mode === "signup" ? "Create account" : mode === "confirm" ? "Verify your email" : "Sign in";

  return (
    <div className="modal-backdrop" onClick={onClose}>
      <form className="modal" onSubmit={submit} onClick={(e) => e.stopPropagation()}>
        <button type="button" className="modal-close" onClick={onClose} aria-label="Close">
          ×
        </button>
        <span className="logo dark">
          nova<b>.</b>
        </span>
        <h2>{title}</h2>
        <label>
          Email
          <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} required />
        </label>
        {mode !== "confirm" ? (
          <label>
            Password
            <input
              type="password"
              placeholder="At least 12 characters"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
          </label>
        ) : (
          <label>
            Verification code
            <input placeholder="Code from your email" value={code} onChange={(e) => setCode(e.target.value)} required />
          </label>
        )}
        {error && <p className="error">{error}</p>}
        <button className="btn btn-primary" disabled={busy}>
          {busy ? "Please wait…" : mode === "signup" ? "Create account" : mode === "confirm" ? "Verify and sign in" : "Sign in"}
        </button>
        {mode === "login" && (
          <button type="button" className="link" onClick={() => setMode("signup")}>
            New to Nova? Create an account
          </button>
        )}
        {mode === "signup" && (
          <button type="button" className="link" onClick={() => setMode("login")}>
            Already have an account? Sign in
          </button>
        )}
      </form>
    </div>
  );
}

// ---- Layout ----

function Header({ signedIn, cartCount, search, setSearch, searchCat, setSearchCat, onAuth, onSignOut }) {
  function submit(e) {
    e.preventDefault();
    go(searchCat === "all" ? "" : searchCat);
    document.getElementById("products")?.scrollIntoView({ behavior: "smooth" });
  }

  return (
    <header className="topbar">
      <a className="logo" href="#/" onClick={() => setSearch("")}>
        nova<b>.</b>
      </a>
      <form className="search" onSubmit={submit} role="search">
        <select value={searchCat} onChange={(e) => setSearchCat(e.target.value)} aria-label="Search in">
          <option value="all">All</option>
          {CATEGORIES.map((c) => (
            <option key={c.slug} value={c.slug}>
              {c.label}
            </option>
          ))}
        </select>
        <input value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Search Nova Store" aria-label="Search" />
        <button aria-label="Search">{Ui.search()}</button>
      </form>
      <button className="nav-item" onClick={signedIn ? onSignOut : onAuth}>
        <small>{signedIn ? "Hello, welcome back" : "Hello, sign in"}</small>
        <strong>{signedIn ? "Sign out" : "Account"}</strong>
      </button>
      <a className="nav-item" href="#/orders">
        <small>Returns</small>
        <strong>&amp; Orders</strong>
      </a>
      <a className="nav-cart" href="#/cart" aria-label={`Cart, ${cartCount} items`}>
        <span className="cart-icon">
          {Ui.cart()}
          <span className="badge">{cartCount}</span>
        </span>
        <strong>Cart</strong>
      </a>
    </header>
  );
}

function SubNav({ route }) {
  const active = (key) => (route.view === "shop" ? route.category === key : route.view === key);
  return (
    <nav className="subnav">
      <a className={active("all") ? "active" : ""} href="#/">
        All products
      </a>
      {CATEGORIES.map((c) => (
        <a key={c.slug} className={active(c.slug) ? "active" : ""} href={`#/${c.slug}`}>
          {c.label}
        </a>
      ))}
      <a className={active("orders") ? "active" : ""} href="#/orders">
        Your orders
      </a>
    </nav>
  );
}

function Footer() {
  return (
    <footer>
      <button className="back-to-top" onClick={() => window.scrollTo({ top: 0, behavior: "smooth" })}>
        Back to top
      </button>
      <div className="footer-main">
        <div>
          <span className="logo">
            nova<b>.</b>
          </span>
          <p>Everyday tech, delivered by a fully serverless store on AWS.</p>
        </div>
        <div>
          <h4>Shop</h4>
          <a href="#/">All products</a>
          {CATEGORIES.map((c) => (
            <a key={c.slug} href={`#/${c.slug}`}>
              {c.label}
            </a>
          ))}
        </div>
        <div>
          <h4>Your account</h4>
          <a href="#/cart">Your cart</a>
          <a href="#/orders">Your orders</a>
        </div>
      </div>
      <p className="copyright">© {new Date().getFullYear()} Nova Store</p>
    </footer>
  );
}

// ---- Shop ----

function Hero({ products }) {
  return (
    <section className="hero-wrap">
      <div className="hero">
        <div className="hero-copy">
          <h1>Gear that keeps up with your day.</h1>
          <p>Keyboards, wearables and audio from Nova — ordered in a few taps, tracked until it arrives.</p>
          <button className="btn btn-primary btn-lg" onClick={() => document.getElementById("products")?.scrollIntoView({ behavior: "smooth" })}>
            Shop all products
          </button>
        </div>
        {Ui.sparkle()}
      </div>
      <div className="category-cards">
        {CATEGORIES.map((c) => {
          const items = products.filter((p) => categoryOf(p) === c.key);
          if (items.length === 0) return null;
          const from = Math.min(...items.map((p) => Number(p.price)));
          const preview = items.slice(0, items.length === 1 ? 1 : 2);
          return (
            <a key={c.slug} className="category-card" href={`#/${c.slug}`}>
              <h3>{c.label}</h3>
              <div className={`thumbs n${preview.length}`}>
                {preview.map((p) => (
                  <div key={p.id} className={`thumb tone-${c.tone}`}>
                    <ProductIcon name={iconFor(p)} tone={c.tone} size={60} />
                  </div>
                ))}
              </div>
              <p className="muted">
                {items.length} product{items.length === 1 ? "" : "s"} · from {money(from)}
              </p>
              <span className="link">Shop {c.label.toLowerCase()}</span>
            </a>
          );
        })}
      </div>
    </section>
  );
}

function QuantityStepper({ quantity, onChange, compact }) {
  return (
    <div className={`stepper ${compact ? "compact" : ""}`}>
      <button onClick={() => onChange(quantity - 1)} aria-label={quantity === 1 ? "Remove from cart" : "Decrease quantity"}>
        {quantity === 1 ? Ui.trash() : "−"}
      </button>
      <span>{quantity}</span>
      <button onClick={() => onChange(quantity + 1)} disabled={quantity >= MAX_QUANTITY} aria-label="Increase quantity">
        +
      </button>
    </div>
  );
}

function ProductCard({ product, quantity, lowest, onQuantity }) {
  const tone = toneOf(product);
  return (
    <article className="product">
      <div className={`product-media tone-${tone}`}>
        {lowest && <span className="tag">Lowest price</span>}
        <ProductIcon name={iconFor(product)} tone={tone} size={72} />
        {quantity === 0 && (
          <button className="quick-add" onClick={() => onQuantity(1)} aria-label={`Add ${product.name} to cart`}>
            +
          </button>
        )}
      </div>
      <div className="product-body">
        <h3>{product.name}</h3>
        <p className="muted">{product.description}</p>
        <Price value={product.price} />
        {quantity === 0 ? (
          <button className="btn btn-primary" onClick={() => onQuantity(1)}>
            Add to cart
          </button>
        ) : (
          <QuantityStepper quantity={quantity} onChange={onQuantity} />
        )}
      </div>
    </article>
  );
}

function Shop({ route, products, loading, search, searchCat, qtyOf, setQuantity }) {
  const [sort, setSort] = useState("featured");
  const category = CATEGORIES.find((c) => c.slug === route.category);
  const query = search.trim().toLowerCase();

  const list = useMemo(() => {
    let items = products.filter((p) => !category || categoryOf(p) === category.key);
    if (query) {
      const inCat = CATEGORIES.find((c) => c.slug === searchCat);
      items = items.filter(
        (p) =>
          (!inCat || categoryOf(p) === inCat.key) &&
          `${p.name} ${p.description} ${categoryOf(p)}`.toLowerCase().includes(query)
      );
    }
    const sorted = [...items];
    if (sort === "price-asc") sorted.sort((a, b) => a.price - b.price);
    if (sort === "price-desc") sorted.sort((a, b) => b.price - a.price);
    if (sort === "name") sorted.sort((a, b) => a.name.localeCompare(b.name));
    if (sort === "featured") sorted.sort((a, b) => String(a.id).localeCompare(String(b.id), undefined, { numeric: true }));
    return sorted;
  }, [products, category, query, searchCat, sort]);

  const lowestId = list.length > 1 ? list.reduce((min, p) => (Number(p.price) < Number(min.price) ? p : min)).id : null;
  const showHero = !category && !query;
  const title = query ? `Results for “${search.trim()}”` : category ? category.label : "All products";

  return (
    <>
      {showHero && <Hero products={products} />}
      <section className="container" id="products">
        <div className="section-head">
          <div>
            <h2>{title}</h2>
            <p className="muted">{loading ? "Loading…" : `${list.length} item${list.length === 1 ? "" : "s"}`}</p>
          </div>
          <label className="sort">
            Sort by
            <select value={sort} onChange={(e) => setSort(e.target.value)}>
              <option value="featured">Featured</option>
              <option value="price-asc">Price: low to high</option>
              <option value="price-desc">Price: high to low</option>
              <option value="name">Name</option>
            </select>
          </label>
        </div>
        {!loading && list.length === 0 ? (
          <div className="empty">
            <p>No products match your search.</p>
          </div>
        ) : (
          <div className="grid">
            {list.map((p) => (
              <ProductCard key={p.id} product={p} quantity={qtyOf(p.id)} lowest={p.id === lowestId} onQuantity={(q) => setQuantity(p, q)} />
            ))}
          </div>
        )}
      </section>
    </>
  );
}

// ---- Cart and orders ----

function CartPage({ signedIn, cart, byId, setQuantity, checkout, busy, onAuth }) {
  const lines = cart.filter((i) => byId[i.product_id]);
  const count = lines.reduce((n, i) => n + i.quantity, 0);
  const total = lines.reduce((sum, i) => sum + Number(byId[i.product_id].price) * i.quantity, 0);

  if (!signedIn) {
    return (
      <section className="container page">
        <div className="panel empty">
          <h2>Your Nova cart is waiting</h2>
          <p className="muted">Sign in to see the items in your cart and check out.</p>
          <button className="btn btn-primary" onClick={onAuth}>
            Sign in
          </button>
        </div>
      </section>
    );
  }

  return (
    <section className="container page cart-layout">
      <div className="panel">
        <h2>Shopping cart</h2>
        {lines.length === 0 ? (
          <div className="empty">
            <p className="muted">Your cart is empty.</p>
            <a className="btn btn-primary" href="#/">
              Continue shopping
            </a>
          </div>
        ) : (
          <ul className="cart-lines">
            {lines.map((i) => {
              const p = byId[i.product_id];
              const tone = toneOf(p);
              return (
                <li key={i.product_id}>
                  <div className={`thumb tone-${tone}`}>
                    <ProductIcon name={iconFor(p)} tone={tone} size={48} />
                  </div>
                  <div className="line-info">
                    <h3>{p.name}</h3>
                    <p className="muted">{p.description}</p>
                    <QuantityStepper compact quantity={i.quantity} onChange={(q) => setQuantity(p, q)} />
                  </div>
                  <strong>{money(Number(p.price) * i.quantity)}</strong>
                </li>
              );
            })}
          </ul>
        )}
      </div>
      {lines.length > 0 && (
        <aside className="panel summary">
          <p>
            Subtotal ({count} item{count === 1 ? "" : "s"}): <strong>{money(total)}</strong>
          </p>
          <button className="btn btn-primary" onClick={checkout} disabled={busy}>
            {busy ? "Placing order…" : "Proceed to checkout"}
          </button>
        </aside>
      )}
    </section>
  );
}

function OrdersPage({ signedIn, orders, refresh, onAuth }) {
  if (!signedIn) {
    return (
      <section className="container page">
        <div className="panel empty">
          <h2>Your orders</h2>
          <p className="muted">Sign in to track your orders.</p>
          <button className="btn btn-primary" onClick={onAuth}>
            Sign in
          </button>
        </div>
      </section>
    );
  }
  const sorted = [...orders].sort((a, b) => String(b.created_at ?? "").localeCompare(String(a.created_at ?? "")));
  return (
    <section className="container page">
      <div className="section-head">
        <h2>Your orders</h2>
        <button className="btn btn-outline" onClick={refresh}>
          Refresh
        </button>
      </div>
      {sorted.length === 0 ? (
        <div className="panel empty">
          <p className="muted">No orders yet.</p>
          <a className="btn btn-primary" href="#/">
            Start shopping
          </a>
        </div>
      ) : (
        <ul className="orders">
          {sorted.map((o) => (
            <li key={o.order_id} className="panel">
              <div>
                <small className="muted">Order</small>
                <strong>#{o.order_id.slice(0, 8)}</strong>
              </div>
              <div>
                <small className="muted">Total</small>
                <strong>{money(o.total)}</strong>
              </div>
              <span className={`status ${o.status}`}>{o.status}</span>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

// ---- App ----

export default function App() {
  const [route, setRoute] = useState(parseRoute);
  const [signedIn, setSignedIn] = useState(false);
  const [showAuth, setShowAuth] = useState(false);
  const [products, setProducts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [cart, setCart] = useState([]);
  const [orders, setOrders] = useState([]);
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);
  const [search, setSearch] = useState("");
  const [searchCat, setSearchCat] = useState("all");

  useEffect(() => {
    const onHash = () => setRoute(parseRoute());
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);

  useEffect(() => {
    if (!message) return undefined;
    const t = setTimeout(() => setMessage(""), 5000);
    return () => clearTimeout(t);
  }, [message]);

  const run = useCallback(async (fn) => {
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
    run(async () => setProducts(await api.products())).finally(() => setLoading(false));
    currentToken().then((t) => setSignedIn(Boolean(t)));
  }, [run]);

  useEffect(() => {
    if (signedIn) loadPrivate();
  }, [signedIn, loadPrivate]);

  const byId = useMemo(() => Object.fromEntries(products.map((p) => [p.id, p])), [products]);
  const qtyOf = (id) => cart.find((i) => i.product_id === id)?.quantity ?? 0;
  const cartCount = cart.filter((i) => byId[i.product_id]).reduce((n, i) => n + i.quantity, 0);

  function setQuantity(product, quantity) {
    if (!signedIn) return setShowAuth(true);
    const q = Math.max(0, Math.min(MAX_QUANTITY, quantity));
    const previous = cart;
    // Optimistic update, then sync with the API.
    setCart((items) =>
      q === 0
        ? items.filter((i) => i.product_id !== product.id)
        : items.some((i) => i.product_id === product.id)
          ? items.map((i) => (i.product_id === product.id ? { ...i, quantity: q } : i))
          : [...items, { product_id: product.id, quantity: q }]
    );
    return run(async () => {
      try {
        if (q === 0) await api.removeCartItem(product.id);
        else await api.setCartItem(product.id, q);
      } catch (err) {
        setCart(previous);
        throw err;
      }
    });
  }

  function checkout() {
    setBusy(true);
    run(async () => {
      const order = await api.checkout();
      setMessage(`Order #${order.order_id.slice(0, 8)} placed — total ${money(order.total)}`);
      await loadPrivate();
      go("orders");
    }).finally(() => setBusy(false));
  }

  function logout() {
    signOut();
    setSignedIn(false);
    setCart([]);
    setOrders([]);
  }

  return (
    <div className="app">
      <Header
        signedIn={signedIn}
        cartCount={cartCount}
        search={search}
        setSearch={setSearch}
        searchCat={searchCat}
        setSearchCat={setSearchCat}
        onAuth={() => setShowAuth(true)}
        onSignOut={logout}
      />
      <SubNav route={route} />

      <main>
        {route.view === "shop" && (
          <Shop route={route} products={products} loading={loading} search={search} searchCat={searchCat} qtyOf={qtyOf} setQuantity={setQuantity} />
        )}
        {route.view === "cart" && (
          <CartPage signedIn={signedIn} cart={cart} byId={byId} setQuantity={setQuantity} checkout={checkout} busy={busy} onAuth={() => setShowAuth(true)} />
        )}
        {route.view === "orders" && <OrdersPage signedIn={signedIn} orders={orders} refresh={loadPrivate} onAuth={() => setShowAuth(true)} />}
      </main>

      <Footer />

      {message && (
        <div className="toast" role="status" onClick={() => setMessage("")}>
          {message}
        </div>
      )}

      {showAuth && !signedIn && (
        <AuthModal
          onClose={() => setShowAuth(false)}
          onSignedIn={() => {
            setSignedIn(true);
            setShowAuth(false);
          }}
        />
      )}
    </div>
  );
}
