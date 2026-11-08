/**
 * Writes nginx/csp.conf: a strict Content-Security-Policy with the sha256 of
 * every inline <style> Astro emitted. The site ships no JavaScript at all,
 * so scripts are blocked outright (JSON-LD data blocks are not executed and
 * need no hash).
 */
import { readFile, writeFile, mkdir, readdir } from 'node:fs/promises'
import { createHash } from 'node:crypto'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)))
const dist = path.join(root, 'dist')
const sha = (s) => `'sha256-${createHash('sha256').update(s, 'utf8').digest('base64')}'`
const styles = new Set()
for (const f of (await readdir(dist, { recursive: true })).filter((f) => f.endsWith('.html'))) {
  const html = await readFile(path.join(dist, f), 'utf8')
  for (const m of html.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/g)) if (m[1].trim()) styles.add(sha(m[1]))
  if (/<script\b(?![^>]*application\/ld\+json)/i.test(html)) throw new Error(`${f}: unexpected <script> — the site ships no JS`)
}
const csp = [
  "default-src 'self'",
  "script-src 'none'",
  `style-src 'self' ${[...styles].join(' ')}`,
  "img-src 'self' data:",
  "font-src 'self'",
  "connect-src 'none'",
  "frame-ancestors 'none'",
  "base-uri 'self'",
  "form-action 'none'",
  "object-src 'none'",
].join('; ')
await mkdir(path.join(root, 'nginx'), { recursive: true })
await writeFile(path.join(root, 'nginx', 'csp.conf'), `add_header Content-Security-Policy "${csp}" always;\n`)
console.log(`csp.conf: ${styles.size} style hash(es)`)
