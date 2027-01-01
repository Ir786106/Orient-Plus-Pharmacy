// Intentional synthetic releases only. No ordinary-push publication.
import {assertRevision, version} from './native_version.mjs';

export function releaseAuthorization({eventName, repository, ref, event, revision, actor, triggeringActor}) {
  assertRevision(revision);
  if(eventName!=='push' || repository!=='Ir786106/Orient-Plus-Pharmacy' ||
     event?.repository?.full_name!==repository || actor?.toLowerCase()!=='ir786106' ||
     triggeringActor?.toLowerCase()!=='ir786106' || event?.sender?.login?.toLowerCase()!=='ir786106' || event?.created!==true ||
     event?.deleted!==false || event?.forced!==false || event?.ref!==ref)
    throw Error('Unauthorized release trigger; require newly created repository tag');
  const tag=ref.startsWith('refs/tags/') ? ref.slice(10) : '';
  // Stable releases are intentionally blocked while the application is synthetic.
  if(!/^v\d+\.\d+\.\d+-(?:demo|beta\.[1-9]\d*)$/.test(tag) ||
      !tag.startsWith('v'+version+'-')) throw Error('Tag must match actual Flutter version and demo/beta label');
  return tag;
}

export function requireRun(run, {workflowId, revision, repository}) {
  assertRevision(revision);
  if(!run || run.workflow_id!==workflowId || run.head_sha!==revision ||
      run.event!=='push' || run.head_branch!=='development/phase-6' ||
      run.head_repository?.full_name!==repository ||
      run.status!=='completed' || run.conclusion!=='success' ||
      !Number.isSafeInteger(run.id) || !Number.isSafeInteger(run.run_attempt) || run.run_attempt<1)
    throw Error('Exact-source successful development workflow required');
  return run;
}

// Only publish a reviewed release commit contained in main; no release from a side branch alone.
export function requireMainHistory(comparison, revision) {
  assertRevision(revision);
  if (!comparison || comparison.base_commit?.sha !== revision ||
      comparison.merge_base_commit?.sha !== revision || comparison.behind_by !== 0 ||
      !['ahead','identical'].includes(comparison.status))
    throw Error('Exact release source must be in main history');
}

export function requireJobs(jobs, required) {
  if(!Array.isArray(jobs) || required.some(name=>
    jobs.filter(j=>j.name===name && j.status==='completed' && j.conclusion==='success').length!==1))
    throw Error('Required workflow jobs did not all pass');
}

export function releaseLookup(status, data) {
  if(status===404)return null;
  if(status!==200 || !data || !Array.isArray(data.assets))throw Error('Release lookup failed; no publication');
  return data;
}

export function existingDecision(existing, {tag, revision, resolvedTag, assets}) {
  assertRevision(revision);
  if(resolvedTag!==revision)throw Error('Tag points at a different revision');
  if(existing===null)return 'create';
  if(existing.tag_name!==tag || existing.draft!==false || existing.prerelease!==true ||
      existing.assets.length!==assets.length)throw Error('Existing release differs or incomplete; choose a new version');
  for(const expected of assets){
    const matches=existing.assets.filter(a=>a.name===expected.name);
    if(matches.length!==1 || matches[0].state!=='uploaded' ||
        matches[0].size!==expected.size || matches[0].digest!=='sha256:'+expected.sha256)
      throw Error('Existing release asset differs: '+expected.name);
  }
  return 'already-published';
}

// The service must never overwrite or delete. Workflow concurrency serializes tags;
// an external race still fails closed if create rejects.
export async function publishOnce(service, expected) {
  const current=await service.lookup();
  const resolvedTag=await service.resolveTag();
  const decision=existingDecision(current,{...expected,resolvedTag});
  if(decision==='already-published')return decision;
  await service.create();
  const after=await service.lookup();
  if(after===null || existingDecision(after,{...expected,resolvedTag:await service.resolveTag()})!=='already-published')
    throw Error('Post-publication verification failed; inspect release without overwriting');
  return 'published';
}
