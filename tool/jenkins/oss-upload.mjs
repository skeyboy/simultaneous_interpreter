import { createReadStream } from 'node:fs'
import { lstat, realpath, readdir, readFile, writeFile } from 'node:fs/promises'
import { randomUUID, createHash } from 'node:crypto'
import { Readable } from 'node:stream'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const API_BASE = 'http://39.108.75.131:5000'
const MAX_FILE_SIZE = 500 * 1024 * 1024 - 1024 * 1024

function serviceBase(value) {
  const base = new URL(value || API_BASE)
  if (!['http:', 'https:'].includes(base.protocol) || base.username || base.password || base.search || base.hash || base.pathname !== '/') {
    throw new Error('OSS_API_BASE_URL 必须是无凭据、无路径的 HTTP(S) 服务地址')
  }
  return base
}

async function responseJson(response) {
  if (!response.ok) throw new Error(`OSS 接口请求失败，HTTP ${response.status}`)
  let data
  try { data = await response.json() } catch { throw new Error('OSS 接口未返回有效 JSON') }
  if (data?.success !== true) throw new Error('OSS 接口未确认操作成功')
  return data
}

export const PUBLIC_URL = 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe'
export async function prepareInstallerUpload(workspace) {
  const artifactsRoot = await realpath(path.join(workspace, 'artifacts'))
  const names = (await readdir(artifactsRoot)).filter(name => name.endsWith('-setup.exe'))
  if (names.length !== 1) throw new Error('Expected exactly one verified setup.exe')
  const absolute = path.join(artifactsRoot, names[0])
  const info = await lstat(absolute)
  if (!info.isFile() || info.isSymbolicLink() || info.size <= 0 || info.size > MAX_FILE_SIZE) {
    throw new Error('Installer must be a regular nonempty file below the upload request limit (499 MiB)')
  }
  const sha256 = await hashFile(absolute)
  const checksums = await readFile(absolute.replace(/-setup\.exe$/, '.sha256'), 'utf8')
  const entries = checksums.trim().split(/\r?\n/).map(line => line.match(/^([a-f0-9]{64})\s+\*?(.+)$/i))
    .filter(entry => entry && entry[2] === names[0])
  if (entries.length !== 1 || entries[0][1].toLowerCase() !== sha256) throw new Error('Installer SHA-256 mismatch')
  return { directory: 'download/app', file: { name: 'interpreter-pnuts.exe', absolute, size: info.size },
    sourceName: names[0], sha256, publicUrl: PUBLIC_URL }
}
async function hashFile(absolute) {
  const hash = createHash('sha256')
  for await (const chunk of createReadStream(absolute)) hash.update(chunk)
  return hash.digest('hex')
}

export function createOssClient(env, fetchImpl = fetch) {
  const base = serviceBase(env.OSS_API_BASE_URL)
  let token
  return {
    async login() {
      if (!env.OSS_USERNAME || !env.OSS_PASSWORD) throw new Error('请配置 Jenkins 凭据 pnuts-oss-upload-account')
      const data = await responseJson(await fetchImpl(new URL('/api/auth/login', base), {
        method: 'POST', redirect: 'error', signal: AbortSignal.timeout(30000),
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ username: env.OSS_USERNAME, password: env.OSS_PASSWORD }),
      }))
      if (typeof data.token !== 'string' || !/^[a-f0-9]{32}$/i.test(data.token)) throw new Error('OSS 登录返回的 Token 无效')
      token = data.token
    },
    async upload(file, directory) {
      if (!token) throw new Error('OSS 尚未登录')
      const boundary = `pnuts-${randomUUID()}`
      const start = Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="directory"\r\n\r\n${directory}`
        + `\r\n--${boundary}\r\nContent-Disposition: form-data; name="keepOriginalName"\r\n\r\ntrue`
        + `\r\n--${boundary}\r\nContent-Disposition: form-data; name="file"; filename="${file.name}"\r\nContent-Type: application/octet-stream\r\n\r\n`)
      const end = Buffer.from(`\r\n--${boundary}--\r\n`)
      const body = Readable.from((async function* () {
        yield start
        for await (const chunk of createReadStream(file.absolute)) yield chunk
        yield end
      })())
      let data
      try {
        data = await responseJson(await fetchImpl(new URL('/api/upload', base), {
          method: 'POST', redirect: 'error', signal: AbortSignal.timeout(20 * 60 * 1000), duplex: 'half',
          headers: {
            Authorization: `Bearer ${token}`,
            'Content-Type': `multipart/form-data; boundary=${boundary}`,
            'Content-Length': String(start.length + file.size + end.length),
          },
          body,
        }))
      } finally {
        body.destroy()
      }
      if (data.fileName !== file.name || data.fileSize !== file.size) throw new Error('OSS 上传回执的文件名或大小不匹配')
      return { name: file.name, size: file.size, replaced: data.isReplaced === true }
    },
  }
}

export async function deliverInstaller(plan, client, saveReport) {
  const report = { directory: plan.directory, publicUrl: plan.publicUrl, sourceName: plan.sourceName, sha256: plan.sha256, status: 'UPLOADING' }
  await saveReport(report)
  try {
    await client.login()
    report.uploaded = await client.upload(plan.file, plan.directory)
    report.status = 'SUCCESS'
    await saveReport(report)
    return report
  } catch (error) {
    report.status = 'FAILED'
    await saveReport(report)
    throw error
  }
}

async function main() {
  const workspace = process.env.WORKSPACE
  if (!workspace) throw new Error('WORKSPACE is missing')
  const reportPath = path.join(workspace, 'artifacts', 'oss-upload.json')
  const save = report => writeFile(reportPath, JSON.stringify(report, null, 2) + '\n')
  // Clear any stale success receipt before preflight or authentication.
  await save({ status: 'PENDING', publicUrl: PUBLIC_URL })
  try {
    const plan = await prepareInstallerUpload(workspace)
    await deliverInstaller(plan, createOssClient(process.env), save)
    console.log('[OSS] Installer uploaded: ' + PUBLIC_URL)
  } catch {
    await save({ status: 'FAILED', publicUrl: PUBLIC_URL })
    throw new Error('Installer OSS upload failed; see preflight, credentials or service availability')
  }
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => { console.error('[OSS] ' + error.message); process.exitCode = 1 })
}
