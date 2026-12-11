#requires -Version 7.0
param([Parameter(Mandatory)][string]$PayloadJson)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$p = ConvertFrom-Json $PayloadJson -AsHashtable
if ($p.target.connection -cne 'podman-machine-default-root' -or
    $p.target.uri -cne 'ssh://root@127.0.0.1:55687/run/podman/podman.sock' -or
    $p.deploymentId -cnotmatch '^[0-9a-f]{64}$') { throw 'Unapproved demo acceptance target.' }
$request = @'
const http = require('node:http');
const job = {id: 'demo-job-42', left: 19, right: 23};
const request = http.request({host:'127.0.0.1', port:8080, path:'/jobs', method:'POST'}, response => {
  let body = '';
  response.on('data', chunk => { body += chunk; });
  response.on('end', () => {
    if (response.statusCode !== 200) process.exit(2);
    process.stdout.write(body);
  });
});
request.setTimeout(3000, () => { request.destroy(); process.exit(3); });
request.on('error', () => process.exit(4));
request.end(JSON.stringify(job));
'@
$rows = @(podman --remote=true --connection podman-machine-default-root exec $p.deploymentId node -e $request)
if ($LASTEXITCODE -ne 0 -or $rows.Count -ne 1) { throw 'Demo request did not complete.' }
$job = $rows[0] | ConvertFrom-Json
@{
    deploymentId = $p.deploymentId; imageId = $p.imageId; scenario = 'completed-job'
    expected = 'demo-job-42:completed:42'
    actual = "$($job.id):$($job.status):$($job.result)"
} | ConvertTo-Json -Compress
