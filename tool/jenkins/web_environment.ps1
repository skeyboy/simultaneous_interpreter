function Clear-SiWebBuildEnvironment {
    $metadata=@('BUILD_NUMBER','BUILD_ID','BUILD_URL','BUILD_TAG','BUILD_MODE','BUILD_DISPLAY_NAME','JOB_NAME','JOB_BASE_NAME','JOB_URL','JOB_DISPLAY_URL',
        'RUN_DISPLAY_URL','RUN_ARTIFACTS_DISPLAY_URL','RUN_CHANGES_DISPLAY_URL','RUN_TESTS_DISPLAY_URL','EXECUTOR_NUMBER','NODE_NAME','NODE_LABELS',
        'WORKSPACE','WORKSPACE_TMP','STAGE_NAME','APP_REF','APP_VERSION','SOURCE_BUILD','TARGET_ARCH','WEB_BRANCH','WEB_SCRIPT')
    foreach($item in @(Get-ChildItem Env:|Where-Object {$_.Name -match '^(SI_|JENKINS_|HUDSON_)' -or $_.Name -in $metadata})) {
        [Environment]::SetEnvironmentVariable($item.Name,$null,'Process')
    }
}
