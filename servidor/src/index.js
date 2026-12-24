// Relé de Akai Yoru: junta en una sala privada a los que tienen el mismo código y les pasa los paquetes a los demás.
// No guarda partidas ni nombres, ni sabe qué dicen los paquetes. Pensado para el plan gratuito de Cloudflare (Workers + Durable Objects).
import { DurableObject } from "cloudflare:workers";

const MAX = 4, TOPE = 256 * 1024, POR_SEGUNDO = 90;
const CODIGO = /^[A-HJ-NP-Z2-9]{6}$/;
// Los números de cierre los entiende el juego (src/open/relay_peer.gd)
const NO_EXISTE = 4004, LLENA = 4003, SE_FUE = 4001, OCUPADA = 4009, ABUSO = 4008, VERSION = 4010;

export default {
  async fetch(req, env) {
    const u = new URL(req.url), m = u.pathname.match(/^\/sala\/([A-Z0-9]{6})$/);
    if (u.pathname === "/") return new Response("Akai Yoru");
    if (!m || !CODIGO.test(m[1])) return new Response("no", { status: 404 });
    if (req.headers.get("Upgrade") !== "websocket") return new Response("websocket", { status: 426 });
    return env.SALA.get(env.SALA.idFromName(m[1])).fetch(req);
  },
};

export class Sala extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("p", "P")); // latido sin despertar a la sala
    this.ritmo = new Map();
  }

  gente() { // los que siguen conectados de verdad
    return this.ctx.getWebSockets().filter((w) => w.readyState === 1 && w.deserializeAttachment());
  }

  async fetch(req) {
    const u = new URL(req.url), dueño = u.searchParams.get("rol") === "abre", v = (u.searchParams.get("v") || "").slice(0, 24), k = (u.searchParams.get("k") || "").slice(0, 40);
    const [cliente, w] = Object.values(new WebSocketPair());
    let g = this.gente(), jefe = g.find((x) => x.deserializeAttachment().id === 1);
    if (dueño && jefe && k && jefe.deserializeAttachment().k === k) { // se le había cortado y vuelve: toma el lugar de la conexión vieja
      this.sale(jefe); this.echa(jefe, SE_FUE);
      g = this.gente(); jefe = null;
    }
    const no = (c, t) => { w.accept(); w.close(c, t); return new Response(null, { status: 101, webSocket: cliente }); };
    if (dueño && jefe) return no(OCUPADA, "ocupada");
    if (!dueño && !jefe) return no(NO_EXISTE, "no existe");
    if (g.length >= MAX) return no(LLENA, "llena");
    if (!dueño && jefe.deserializeAttachment().v !== v) return no(VERSION, "version");
    let id = 1;
    if (!dueño) do id = 2 + (crypto.getRandomValues(new Uint32Array(1))[0] % 2147483000); while (g.some((x) => x.deserializeAttachment().id === id));
    this.ctx.acceptWebSocket(w);
    w.serializeAttachment({ id, v, k: dueño ? k : "" });
    w.send(JSON.stringify({ t: "hola", id, pares: g.map((x) => x.deserializeAttachment().id) }));
    for (const x of g) this.manda(x, JSON.stringify({ t: "entra", id }));
    return new Response(null, { status: 101, webSocket: cliente });
  }

  // Primero el aviso y después el cierre: el cierre solo puede tardar en llegar
  echa(w, c) { this.manda(w, JSON.stringify({ t: "fin", c })); try { w.close(c); } catch { /* ya cerrado */ } }
  manda(w, d) { try { w.send(d); } catch { /* se está yendo */ } }

  // Trama: varios [destino i32][modo u8][largo u32][datos]. Destino 0 = todos, -n = todos menos n. Sale igual, con el origen en lugar del destino.
  webSocketMessage(w, d) {
    const yo = w.deserializeAttachment();
    if (!yo || typeof d === "string") return;
    const s = Math.floor(Date.now() / 1000), r = this.ritmo.get(yo.id) || [s, 0];
    if (r[0] !== s) { r[0] = s; r[1] = 0; }
    this.ritmo.set(yo.id, r);
    if (++r[1] > POR_SEGUNDO || d.byteLength > TOPE) return this.echa(w, ABUSO);
    const v = new DataView(d), cajas = new Map(this.gente().filter((x) => x !== w).map((x) => [x.deserializeAttachment().id, [x, []]]));
    for (let i = 0; i + 9 <= d.byteLength; ) {
      const a = v.getInt32(i, true), n = v.getUint32(i + 5, true), fin = i + 9 + n;
      if (fin > d.byteLength) return this.echa(w, ABUSO);
      v.setInt32(i, yo.id, true);
      for (const [id, c] of cajas) if (a === 0 || a === id || (a < 0 && -a !== id)) c[1].push(new Uint8Array(d, i, 9 + n));
      i = fin;
    }
    for (const [x, partes] of cajas.values()) {
      if (!partes.length) continue;
      const o = new Uint8Array(partes.reduce((t, p) => t + p.length, 0));
      let k = 0;
      for (const p of partes) { o.set(p, k); k += p.length; }
      this.manda(x, o);
    }
  }

  sale(w) {
    const yo = w.deserializeAttachment();
    if (!yo) return;
    w.serializeAttachment(null);
    this.ritmo.delete(yo.id);
    for (const x of this.gente()) {
      if (yo.id === 1) this.echa(x, SE_FUE);
      else this.manda(x, JSON.stringify({ t: "sale", id: yo.id }));
    }
  }

  webSocketClose(w, c) { this.sale(w); try { w.close(1000); } catch { /* ya cerrado */ } }
  webSocketError(w) { this.sale(w); }
}
