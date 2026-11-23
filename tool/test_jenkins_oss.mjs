import assert from 'node:assert/strict'
import { mkdtemp, mkdir, writeFile, readFile, rm } from 'node:fs/promises'
import { createHash } from 'node:crypto'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import path from 'node:path'
import test from 'node:test'
import { createOssClient, deliverInstaller, prepareInstallerUpload, PUBLIC_URL } from './jenkins/oss-upload.mjs'

async function fixture(t) {
  const root = await mkdtemp(path.join(tmpdir(), 'si-oss-'))
  t.after(() => rm(root, { recursive: true, force: true }))
  await mkdir(path.join(root, 'artifacts'))
  const name = 'simultaneous-interpreter-1.2.3+4-windows-universal-release-setup.exe'
  const file = path.join(root, 'artifacts', name)
  const sums = file.replace(/-setup\.exe$/, '.sha256')
  await writeFile(file, 'MZ installer fixture')
  await writeFile(sums, `${createHash('sha256').update(await readFile(file)).digest('hex')}  ${name}\n`)
  return { root, file, sums }
}

test('selects the verified installer and fixed object regardless of version', async t => {
  const { root, file, sums } = await fixture(t)
  const plan = await prepareInstallerUpload(root)
  assert.equal(plan.directory, 'download/app')
  assert.equal(plan.file.name, 'interpreter-pnuts.exe')
  assert.equal(plan.publicUrl, PUBLIC_URL)
  await writeFile(sums, '0'.repeat(64) + '  ' + path.basename(file))
  await assert.rejects(prepareInstallerUpload(root), /SHA-256/)
  await writeFile(path.join(root, 'artifacts', 'other-setup.exe'), 'MZ')
  await assert.rejects(prepareInstallerUpload(root), /exactly one/)
})

test('logs in and streams two uploads to the same object with overwrite enabled', async t => {
  const { root } = await fixture(t)
  const requests = []
  let uploads = 0
  const server = createServer(async (req, res) => {
    const chunks = []
    for await (const chunk of req) chunks.push(chunk)
    const body = Buffer.concat(chunks)
    requests.push(req.url)
    res.setHeader('Content-Type', 'application/json')
    if (req.url === '/api/auth/login') {
      assert.deepEqual(JSON.parse(body), { username: 'fixture', password: 'secret' })
      return res.end(JSON.stringify({ success: true, token: 'a'.repeat(32) }))
    }
    assert.equal(req.headers.authorization, 'Bearer ' + 'a'.repeat(32))
    assert.equal(Number(req.headers['content-length']), body.length)
    assert.match(body.toString(), /name="directory"\r\n\r\ndownload\/app\r\n/)
    assert.match(body.toString(), /name="keepOriginalName"\r\n\r\ntrue\r\n/)
    assert.match(body.toString(), /filename="interpreter-pnuts.exe"/)
    assert.match(body.toString(), /MZ installer fixture/)
    res.end(JSON.stringify({ success: true, fileName: 'interpreter-pnuts.exe', fileSize: 20, isReplaced: ++uploads > 1 }))
  })
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  t.after(() => new Promise(resolve => server.close(resolve)))
  const client = createOssClient({ OSS_API_BASE_URL: `http://127.0.0.1:${server.address().port}`, OSS_USERNAME: 'fixture', OSS_PASSWORD: 'secret' })
  const reports = []
  const plan = await prepareInstallerUpload(root)
  await deliverInstaller(plan, client, report => reports.push(structuredClone(report)))
  const second = await deliverInstaller(plan, client, report => reports.push(structuredClone(report)))
  assert.equal(second.uploaded.replaced, true)
  assert.deepEqual(reports.map(r => r.status), ['UPLOADING', 'SUCCESS', 'UPLOADING', 'SUCCESS'])
  assert.deepEqual(requests, ['/api/auth/login', '/api/upload', '/api/auth/login', '/api/upload'])
})

test('rejects missing credentials, bad login and invalid upload receipts', async () => {
  await assert.rejects(createOssClient({}).login(), /凭据/)
  for (const reply of [{ success: false }, { success: true, token: 'bad' }]) {
    await assert.rejects(createOssClient({ OSS_USERNAME: 'fixture', OSS_PASSWORD: 'secret' }, async () => Response.json(reply)).login())
  }
  for (const reply of [{ success: false }, { success: true, fileName: 'wrong.exe', fileSize: 1 }, { success: true, fileName: 'interpreter-pnuts.exe', fileSize: 999 }]) {
    const reports = []
    const client = createOssClient({ OSS_USERNAME: 'fixture', OSS_PASSWORD: 'secret' }, async url => Response.json(url.pathname.endsWith('/login') ? { success: true, token: 'a'.repeat(32) } : reply))
    await assert.rejects(deliverInstaller({ file: { name: 'interpreter-pnuts.exe', absolute: new URL(import.meta.url), size: 1 }, directory: 'download/app' }, client, report => reports.push(structuredClone(report))))
    assert.deepEqual(reports.map(r => r.status), ['UPLOADING', 'FAILED'])
  }
})
