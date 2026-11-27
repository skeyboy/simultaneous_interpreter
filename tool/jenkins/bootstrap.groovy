import jenkins.model.Jenkins
import jenkins.model.JenkinsLocationConfiguration
import hudson.security.HudsonPrivateSecurityRealm
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.slaves.DumbSlave
import hudson.slaves.JNLPLauncher
import hudson.slaves.RetentionStrategy
import hudson.model.Node
import hudson.model.ParametersDefinitionProperty
import hudson.model.ChoiceParameterDefinition
import hudson.model.StringParameterDefinition
import hudson.model.BooleanParameterDefinition
import hudson.slaves.EnvironmentVariablesNodeProperty
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsFlowDefinition
import org.jenkinsci.plugins.workflow.job.properties.DisableConcurrentBuildsJobProperty
import jenkins.model.BuildDiscarderProperty
import hudson.tasks.LogRotator
import org.biouno.unochoice.ChoiceParameter
import org.biouno.unochoice.CascadeChoiceParameter
import org.biouno.unochoice.model.GroovyScript
import org.jenkinsci.plugins.scriptsecurity.sandbox.groovy.SecureGroovyScript
import org.jenkinsci.plugins.scriptsecurity.scripts.ScriptApproval
import org.jenkinsci.plugins.structs.describable.DescribableModel
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.CredentialsScope
import org.jenkinsci.plugins.plaincredentials.impl.StringCredentialsImpl
import hudson.util.Secret
import com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl
import groovy.json.JsonSlurper

def j = Jenkins.get()
def config = new JsonSlurper().parse(new File(j.rootDir.parentFile,'installation.json'))
def privateFile = new File(j.rootDir.parentFile,'private/bootstrap.json')
def secrets = new JsonSlurper().parse(privateFile)
def marker = new File(j.rootDir,'si-configured')
if (!marker.exists()) {
    def realm = new HudsonPrivateSecurityRealm(false)
    realm.createAccount(secrets.username, secrets.password)
    j.securityRealm = realm
    def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
    strategy.allowAnonymousRead = false
    j.authorizationStrategy = strategy
}
j.numExecutors = 0
j.slaveAgentPort = -1
JenkinsLocationConfiguration.get().url = config.publicUrl ?: config.url
def provider = SystemCredentialsProvider.getInstance()
if (secrets.larkWebhook && !provider.credentials.any { it.id == 'lark-build-webhook' }) {
    provider.credentials.add(new StringCredentialsImpl(CredentialsScope.GLOBAL,'lark-build-webhook','Lark build notifications',Secret.fromString(secrets.larkWebhook)))
    provider.save()
}
if (!provider.credentials.any { it.id=='jenkins-notification-login' }) {
    provider.credentials.add(new UsernamePasswordCredentialsImpl(CredentialsScope.GLOBAL,'jenkins-notification-login','Jenkins login included in requested success notifications',secrets.username,secrets.password))
    provider.save()
}
new GroovyShell(j.pluginManager.uberClassLoader).evaluate(new File(config.pipelineRoot,'tool/jenkins/public-downloads.groovy'))
if (!j.getNode('windows-local')) {
    def agent = new DumbSlave('windows-local',config.agentRoot,new JNLPLauncher())
    agent.numExecutors = 1
    agent.mode = Node.Mode.EXCLUSIVE
    agent.retentionStrategy = new RetentionStrategy.Always()
    j.addNode(agent)
}
def agent = j.getNode('windows-local')
agent.numExecutors = (config.executors ?: 1) as int
agent.labelString = 'windows-package windows-main windows-' + config.environment.SI_NATIVE_ARCH + (config.architectures.contains('x64') ? ' windows-x64' : '')
agent.nodeProperties.replace(new EnvironmentVariablesNodeProperty(config.environment.collect { k,v -> new EnvironmentVariablesNodeProperty.Entry(k.toString(),v.toString()) }))
agent.save()
// Updating the saved Node alone does not resize an already-connected Computer.
agent.toComputer()?.setNumExecutors(agent.numExecutors)
new File(j.rootDir.parentFile,'private/agent-secret.txt').text = agent.toComputer().jnlpMac

def catalogPath = config.catalog.replace('\\','/')
def branchesScript = """
def data = new groovy.json.JsonSlurper().parse(new File('${catalogPath}'))
return data.branches.collect { it.name == 'test_yz_2.3.8' ? it.name + ':selected' : it.name }
"""
def scriptsScript = """
def data = new groovy.json.JsonSlurper().parse(new File('${catalogPath}'))
def entry = data.branches.find { it.name == WEB_BRANCH }
if (!entry) return ['NO_COMPATIBLE_SCRIPT:disabled']
def preferred = BUILD_MODE == 'debug' ? 'build:test' : 'build'
return entry.scripts.collect { it.name == preferred ? it.name + ':selected' : it.name }
"""
def groovyScript = { text -> new GroovyScript(new SecureGroovyScript(text,false,null).configuringWithNonKeyItem(),new SecureGroovyScript("return ['CATALOG_UNAVAILABLE:disabled']",true,null)) }
def branchParameter = DescribableModel.of(ChoiceParameter).instantiate([name:'WEB_BRANCH',description:'Web 仓库分支（仅显示兼容的构建脚本）',randomName:'si-web-branch',script:groovyScript(branchesScript),choiceType:'PT_SINGLE_SELECT',filterable:true,filterLength:1])
def scriptParameter = DescribableModel.of(CascadeChoiceParameter).instantiate([name:'WEB_SCRIPT',description:'实际执行 npm run 所选 script；与应用 Debug/Release 独立',randomName:'si-web-script',script:groovyScript(scriptsScript),choiceType:'PT_SINGLE_SELECT',referencedParameters:'WEB_BRANCH,BUILD_MODE',filterable:true,filterLength:1])
// Only these two administrator-installed catalog readers are approved.
def approvedReaders = [branchesScript.toString().trim(),scriptsScript.toString().trim()]
new ArrayList(ScriptApproval.get().pendingScripts).findAll { it.script.trim() in approvedReaders }.each { ScriptApproval.get().approveScript(it.hash) }
def job = j.getItem('simultaneous-interpreter') ?: j.createProject(WorkflowJob,'simultaneous-interpreter')
job.description = '选择 Web 分支、Flutter 模式和 npm script，构建内置 assets 的 Windows 安装包。安装包免登录下载；后台和内部输入需登录。SOURCE_BUILD 固定历史源码；空值构建分支最新版。'
job.definition = new CpsFlowDefinition(new File(config.pipelineRoot,'Jenkinsfile').getText('UTF-8'),true)
job.addProperty(new DisableConcurrentBuildsJobProperty())
job.addProperty(new BuildDiscarderProperty(new LogRotator(30,20,14,10)))
job.addProperty(new hudson.plugins.copyartifact.CopyArtifactPermissionProperty('simultaneous-interpreter-x64,simultaneous-interpreter-arm64'))
job.removeProperty(ParametersDefinitionProperty)
job.addProperty(new ParametersDefinitionProperty([
    branchParameter,
    new ChoiceParameterDefinition('BUILD_MODE',['release','debug'] as String[],'Flutter 应用模式，与 Web 环境独立'),
    scriptParameter,
    new ChoiceParameterDefinition('TARGET_ARCH',config.architectures as String[],'目标架构；universal 包含 x64 和 ARM64'),
    new StringParameterDefinition('APP_REF','main','桌面应用分支或完整 SHA'),
    new StringParameterDefinition('APP_VERSION','','可选 major.minor.patch；留空读取源码或来源记录'),
    new BooleanParameterDefinition('UPLOAD_OSS',false,'确认上传 OSS：覆盖 download/app/interpreter-pnuts.exe，上传成功后推送固定 CDN 下载地址'),
    new StringParameterDefinition('SOURCE_BUILD','','可选历史构建编号；固定其应用/Web SHA、模式和 npm script，生成新版本编号')
]))
job.save()
['x64','arm64'].each { architecture ->
    def childName='simultaneous-interpreter-'+architecture
    def child=j.getItem(childName) ?: j.createProject(WorkflowJob,childName)
    child.description='仅执行 '+architecture+' 原生构建、便携 ZIP 和启动验证；从主流水线接收固定来源输入，不构建 Web、不发送通知。'
    child.definition=new CpsFlowDefinition('def targetArchitecture="'+architecture+'"\n'+new File(config.pipelineRoot,'tool/jenkins/architecture.groovy').getText('UTF-8'),true)
    child.addProperty(new DisableConcurrentBuildsJobProperty())
    child.addProperty(new BuildDiscarderProperty(new LogRotator(30,20,14,10)))
    child.addProperty(new hudson.plugins.copyartifact.CopyArtifactPermissionProperty('simultaneous-interpreter'))
    child.removeProperty(ParametersDefinitionProperty)
    child.addProperty(new ParametersDefinitionProperty([
        new StringParameterDefinition('PARENT_BUILD','','主流水线构建编号'),
        new StringParameterDefinition('INPUT_SHA256','','主流水线输入 ZIP SHA-256'),
        new StringParameterDefinition('INPUT_REVISION','','主流水线工具快照 revision')
    ]))
    child.save()
}
def refresh = j.getItem('refresh-web-build-options') ?: j.createProject(WorkflowJob,'refresh-web-build-options')
refresh.description='刷新私有 Web 仓库分支及兼容 npm scripts，不安装依赖、不执行 Web 代码。'
refresh.addProperty(new DisableConcurrentBuildsJobProperty())
refresh.addProperty(new BuildDiscarderProperty(new LogRotator(14,10,-1,-1)))
refresh.definition = new CpsFlowDefinition('''node('windows-main') {
    timeout(time: 10, unit: 'MINUTES') {
        bat 'node "%SI_CI_ROOT%/tool/jenkins/catalog.cjs" "%SI_WEB_REPOSITORY%" "%SI_CATALOG_GIT%" "%SI_CATALOG%" "%SI_CI_ROOT%/config/web-build.json"'
    }
}''',true)
refresh.save()
def health = j.getItem('validate-build-environment') ?: j.createProject(WorkflowJob,'validate-build-environment')
health.description='仅验证主节点和本机支持的双架构依赖、SDK 登记与已知路径修正；不分配版本、不构建、不上传。'
health.definition = new CpsFlowDefinition('''node('windows-main') {
  ws("C:/sj/environment-${env.BUILD_NUMBER}") {
    deleteDir()
    try {
      timeout(time:5,unit:'MINUTES') {
        withEnv(['TARGET_ARCH=universal']) {
          stage('Validate build environment') {
            bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/check-environment.ps1"'
          }
        }
      }
    } finally {
      archiveArtifacts artifacts:'environment/*.json,environment/**/*.log',allowEmptyArchive:true
    }
  }
}''',true)
health.addProperty(new DisableConcurrentBuildsJobProperty())
health.addProperty(new BuildDiscarderProperty(new LogRotator(30,20,-1,-1)))
health.save()
j.save()
marker.text='Configured by simultaneous_interpreter CI bootstrap'
println('Simultaneous Interpreter jobs and agent configured.')
