import '@testing-library/jest-dom/vitest'

// Node 25 punya `localStorage` global sendiri yang kosong tanpa
// --localstorage-file dan menimpa milik jsdom; ganti dengan versi di memori.
if (typeof globalThis.localStorage?.setItem !== 'function') {
  const mem = new Map<string, string>()
  const storage: Storage = {
    get length() {
      return mem.size
    },
    clear: () => mem.clear(),
    getItem: (k) => mem.get(k) ?? null,
    key: (i) => [...mem.keys()][i] ?? null,
    removeItem: (k) => void mem.delete(k),
    setItem: (k, v) => void mem.set(k, String(v)),
  }
  Object.defineProperty(globalThis, 'localStorage', { value: storage, configurable: true })
  Object.defineProperty(window, 'localStorage', { value: storage, configurable: true })
}

// jsdom tidak punya kanvas; GamingHero cukup tidak menggambar apa pun.
HTMLCanvasElement.prototype.getContext = (() => null) as unknown as HTMLCanvasElement['getContext']
