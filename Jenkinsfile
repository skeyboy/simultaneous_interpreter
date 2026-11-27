// Main pipeline: build Web once, freeze inputs, release the executor while
// architecture jobs run, then collect and assemble the final installer.
def parentId = env.BUILD_NUMBER
def mainNode = null
def mainWorkspace = "C:\\sj\\m${parentId}"
def status = 'FAILURE'
def inputDigest = ''
def revision = ''
def targets = []
def childRuns = [:]
def driver = '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/build.ps1"'
try {
  timeout(time:180,unit:'MINUTES') {
    node('windows-main') {
      mainNode = env.NODE_NAME
      ws(mainWorkspace) {
        stage('Validate build environment') {
          deleteDir()
          try {
            bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/check-environment.ps1"'
          } finally {
            archiveArtifacts artifacts:'environment/*.json,environment/**/*.log',allowEmptyArchive:true
          }
        }
        stage('Resolve pinned sources') {
          bat "${driver} -Phase resolve"
          def record = readJSON file:'build-record.json', returnPojo:true
          revision = record.pipelineRevision
          targets = record.architecture == 'universal' ? ['x64','arm64'] : [record.architecture]
          currentBuild.displayName = "#${parentId} ${record.fullVersion} ${record.buildMode}"
          archiveArtifacts artifacts:'build-record.json',allowEmptyArchive:false
        }
        stage('Build Web resources once') { bat "${driver} -Phase web" }
        stage('Analyze and test') { bat "${driver} -Phase check" }
        stage('Freeze architecture inputs') {
          bat 'node "%SI_CI_ROOT%/tool/jenkins/create-input.cjs" "%WORKSPACE%" "%SI_CI_ROOT%"'
          zip zipFile:'ci-input.zip',dir:'ci-input',archive:false
          inputDigest = sha256 'ci-input.zip'
          writeFile file:'ci-input.sha256',text:inputDigest+'\n'
          archiveArtifacts artifacts:'ci-input.zip,ci-input.sha256',allowEmptyArchive:false,fingerprint:true
        }
      }
    }
    // No node/executor is held here. A single local executor can run both
    // child jobs serially; separate labelled machines run them concurrently.
    stage('Build architecture pipelines') {
      def branches = [:]
      targets.each { architecture ->
        def target = architecture
        branches[target] = {
          def child = build job:"simultaneous-interpreter-${target}",wait:true,propagate:false,parameters:[
            string(name:'PARENT_BUILD',value:parentId),
            string(name:'INPUT_SHA256',value:inputDigest),
            string(name:'INPUT_REVISION',value:revision)
          ]
          childRuns[target] = [number:child.number,url:child.absoluteUrl,result:child.result]
          if(child.result != 'SUCCESS') { error("${target} pipeline ${child.number}: ${child.result}") }
        }
      }
      parallel branches
    }
    node(mainNode) {
      ws(mainWorkspace) {
        stage('Collect and verify architecture outputs') {
          targets.each { target ->
            copyArtifacts projectName:"simultaneous-interpreter-${target}",selector:specific("${childRuns[target].number}"),filter:'input/artifacts/*',target:"child-inputs/${target}",flatten:true
          }
          def record=readJSON file:'build-record.json',returnPojo:true
          record.children=childRuns
          writeJSON file:'build-record.json',json:record,pretty:2
        }
        stage('Assemble and verify installer') {
          bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/merge.ps1"'
        }
        stage('Publish downloads') {
          archiveArtifacts artifacts:'artifacts/*',allowEmptyArchive:false,fingerprint:true
          writeFile file:'public-downloads.ready',text:parentId+'\n'
          archiveArtifacts artifacts:'public-downloads.ready',allowEmptyArchive:false
        }
        if(params.UPLOAD_OSS == true) {
          stage('Upload installer to OSS') {
            try {
              withCredentials([usernamePassword(credentialsId:'pnuts-oss-upload-account',usernameVariable:'OSS_USERNAME',passwordVariable:'OSS_PASSWORD')]) {
                bat '@node "%SI_CI_ROOT%/tool/jenkins/oss-upload.mjs"'
              }
            } finally {
              archiveArtifacts artifacts:'artifacts/oss-upload.json',allowEmptyArchive:true
            }
          }
        }
        status='SUCCESS'
      }
    }
  }
} catch(org.jenkinsci.plugins.workflow.steps.FlowInterruptedException interrupted) {
  status='ABORTED'
  throw interrupted
} finally {
  if(mainNode) {
    node(mainNode) {
      ws(mainWorkspace) {
        bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/stop-build.ps1"'
        withEnv(["SI_BUILD_STATUS=${status}","SI_UPLOAD_OSS=${params.UPLOAD_OSS == true}"]) {
          if(fileExists('build-record.json')) {
            bat "${driver} -Phase finalize"
            archiveArtifacts artifacts:'build-record.json,app/build/package-preflight/**,artifacts/*.log,environment/*.json,environment/**/*.log',allowEmptyArchive:true
          }
          if(status=='SUCCESS' || env.SI_NOTIFY_FAILURES=='true') {
            catchError(buildResult:'UNSTABLE',stageResult:'FAILURE') {
              withCredentials([string(credentialsId:'lark-build-webhook',variable:'LARK_BUILD_WEBHOOK'),usernamePassword(credentialsId:'jenkins-notification-login',usernameVariable:'JENKINS_LOGIN_USERNAME',passwordVariable:'JENKINS_LOGIN_PASSWORD')]) {
                bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%SI_CI_ROOT%/tool/jenkins/notify.ps1"'
              }
            }
          } else { echo 'Development failure/abort retained in Jenkins; no notification sent.' }
        }
        if(status=='SUCCESS') { try {deleteDir()} catch(Exception ignored){echo 'Archived main workspace retained for later cleanup.'} }
      }
    }
  }
}
