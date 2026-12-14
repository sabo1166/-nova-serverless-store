import { currentToken } from "./auth.js";

let baseUrl = "";

export function initApi(config) {
  baseUrl = config.apiUrl.replace(/\/$/, "");
}

async function request(method, path, body) {
  const headers = { "Content-Type": "application/json" };
  const token = await currentToken();
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined,
  });
  if (res.status === 204) return null;
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.message || `Request failed (${res.status})`);
  return data;
}

export const api = {
  products: () => request("GET", "/products").then((d) => d.products),
  cart: () => request("GET", "/cart").then((d) => d.items),
  setCartItem: (product_id, quantity) => request("POST", "/cart", { product_id, quantity }),
  removeCartItem: (product_id) => request("DELETE", `/cart/${encodeURIComponent(product_id)}`),
  orders: () => request("GET", "/orders").then((d) => d.orders),
  checkout: () => request("POST", "/orders"),
};
