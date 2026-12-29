// The app refuses to open an existing database if a migration file's bytes differ
// from the ones the official app was built with, and a few of those files differ
// only by line endings. This reads the official .exe and gives each migration
// the same line endings, so existing instances keep working.
//
//   node match-migrations.mjs <checkout> <official .exe>
import { createHash } from 'node:crypto'
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const [root, exePath] = process.argv.slice(2)
const exe = readFileSync(exePath)
const dir = join(root, 'packages/app-lib/migrations')
const inExe = (text) => exe.includes(createHash('sha384').update(text).digest())

let failed = 0
let count = 0
for (const name of readdirSync(dir).filter((f) => f.endsWith('.sql'))) {
	count++
	const path = join(dir, name)
	const lf = readFileSync(path, 'utf8').replaceAll('\r\n', '\n')
	const crlf = lf.replaceAll('\n', '\r\n')
	if (inExe(lf)) writeFileSync(path, lf)
	else if (inExe(crlf)) {
		writeFileSync(path, crlf)
		console.log(`CRLF  ${name}`)
	} else {
		console.error(`NO MATCH  ${name}`)
		failed++
	}
}
if (failed || !count) {
	console.error(`${failed} of ${count} migrations don't match the official app. Stopping, because this build might not open existing data.`)
	process.exit(1)
}
console.log(`All ${count} migrations match the official app.`)
