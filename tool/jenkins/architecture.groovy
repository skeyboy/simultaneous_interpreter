// Loaded as the definition of a dedicated architecture job by bootstrap.groovy.
// targetArchitecture is fixed by the administrator, never supplied by Web code.
node("windows-${targetArchitecture}") {
  ws("C:\\sj\\${targetArchitecture}-${env.BUILD_NUMBER}-p${params.PARENT_BUILD}") {
    def complete=false
    try {
      timeout(time:90,unit:'MINUTES') {
        stage('Download frozen parent input') {
          deleteDir()
          copyArtifacts projectName:'simultaneous-interpreter', selector:specific(params.PARENT_BUILD), filter:'ci-input.zip,ci-input.sha256', flatten:true
          writeFile file:'prepare.ps1',text:'''$ErrorActionPreference='Stop'
if($env:INPUT_SHA256 -notmatch '^[0-9a-f]{64}$'){throw 'Invalid parent digest'}
if((Get-FileHash './ci-input.zip' -Algorithm SHA256).Hash.ToLowerInvariant() -ne $env:INPUT_SHA256){throw 'Parent input digest mismatch'}
Expand-Archive -LiteralPath './ci-input.zip' -DestinationPath './input'
& './input/ci/tool/jenkins/child.ps1' -Phase prepare -Architecture $env:SI_TARGET_ARCH
'''
          withEnv(["SI_TARGET_ARCH=${targetArchitecture}"]) {
            bat '"%SI_PWSH%" -NoProfile -ExecutionPolicy Bypass -File prepare.ps1'
          }
        }
        stage("Build ${targetArchitecture}") {
          bat "\"%SI_PWSH%\" -NoProfile -ExecutionPolicy Bypass -File \"%WORKSPACE%/input/ci/tool/jenkins/child.ps1\" -Phase build -Architecture ${targetArchitecture}"
        }
        stage('Archive architecture output') {
          bat "\"%SI_PWSH%\" -NoProfile -ExecutionPolicy Bypass -File \"%WORKSPACE%/input/ci/tool/jenkins/child.ps1\" -Phase report -Architecture ${targetArchitecture}"
          archiveArtifacts artifacts:'input/artifacts/*',allowEmptyArchive:false,fingerprint:true
        }
        complete=true
      }
    } finally {
      archiveArtifacts artifacts:'input/environment/*.json,input/environment/**/*.log',allowEmptyArchive:true
      if(fileExists('input/native-root.txt')) {
        def cleanupScript="${pwd()}\\input\\ci\\tool\\jenkins\\stop-build.ps1"
        withEnv(["WORKSPACE=${readFile('input/native-root.txt').trim()}"]) { bat "\"%SI_PWSH%\" -NoProfile -ExecutionPolicy Bypass -File \"${cleanupScript}\"" }
        bat returnStatus:true,script:"\"%SI_PWSH%\" -NoProfile -ExecutionPolicy Bypass -File \"%WORKSPACE%/input/ci/tool/jenkins/child.ps1\" -Phase diagnostics -Architecture ${targetArchitecture}"
        archiveArtifacts artifacts:'input/diagnostics/**',allowEmptyArchive:true
      }
      if(!complete) { archiveArtifacts artifacts:'input/artifacts/*.log,input/artifacts/*.json,input/build-settings.json',allowEmptyArchive:true }
      if(complete) { try {deleteDir()} catch(Exception ignored){echo 'Archived child workspace retained for later cleanup.'} }
      // Child jobs never bind notification credentials or send Lark messages.
    }
  }
}
