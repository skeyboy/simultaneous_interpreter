import hudson.model.UnprotectedRootAction
import hudson.model.Result
import hudson.model.Job
import hudson.security.ACL
import jenkins.model.Jenkins
import org.kohsuke.stapler.StaplerRequest2
import org.kohsuke.stapler.StaplerResponse2

// Anonymous access is limited to verified distribution files of this project.
// Jenkins archives (including private source-input ZIPs) keep their normal ACL.
class SiPublicDownloads implements UnprotectedRootAction {
    String getIconFileName() { null }
    String getDisplayName() { null }
    String getUrlName() { 'downloads' }

    void doDynamic(StaplerRequest2 request, StaplerResponse2 response) {
        if (!(request.method in ['GET','HEAD'])) { response.sendError(405); return }
        def raw=request.restOfPath ?: ''
        def decoded=raw.contains('%') ? URLDecoder.decode(raw.replace('+','%2B'),'UTF-8') : raw
        def segments=decoded.split('/').findAll { it }
        if(segments.size()!=2 || !(segments[0] ==~ /[1-9][0-9]{0,8}/)) { response.sendError(404); return }
        def filename=segments[1]
        if(!(filename ==~ /simultaneous-interpreter-[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+-windows-(x64|arm64|universal)-(debug|release)(-setup\.exe|-portable\.zip|\.sha256)/)) {
            response.sendError(404); return
        }
        def context=ACL.as2(ACL.SYSTEM2)
        try {
            def job=Jenkins.get().getItemByFullName('simultaneous-interpreter',Job.class)
            def run=job?.getBuildByNumber(Integer.parseInt(segments[0]))
            if(!run) { response.sendError(404); return }
            def archive=run.artifactManager.root()
            if(run.result!=Result.SUCCESS && !archive.child('public-downloads.ready').exists()) { response.sendError(404); return }
            def file=archive.child('artifacts/'+filename)
            if(!file.isFile()) { response.sendError(404); return }
            response.setHeader('X-Content-Type-Options','nosniff')
            response.setHeader('Content-Disposition','attachment; filename="'+filename+'"')
            response.setContentType(filename.endsWith('.sha256') ? 'text/plain; charset=utf-8' : 'application/octet-stream')
            def stream=file.open()
            try { response.serveFile(request,stream,file.lastModified(),86400000L,file.length(),filename) }
            finally { stream.close() }
        } finally { context.close() }
    }
}

def j=Jenkins.get()
def extensions=j.getExtensionList(UnprotectedRootAction.class)
new ArrayList(extensions).findAll { it.class.simpleName=='SiPublicDownloads' }.each { extensions.remove(it); j.getActions().remove(it) }
if(j.getActions().any { it.urlName=='downloads' }) { throw new IllegalStateException('The /downloads URL is already registered by another action') }
def action=new SiPublicDownloads()
extensions.add(action)
if(!j.getActions().contains(action))j.getActions().add(action)
println('Anonymous distribution downloads registered at /downloads/<build>/<filename>.')
