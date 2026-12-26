# Union s&box Jobs

Initial scaffold for job definitions, job changes, and job permissions in Union-RP.

## Status

No job gameplay, salary logic, or persistence is implemented yet. This repository is only a module boundary and manifest scaffold.

## Integration

- Add-on id: `union_jobs`.
- Target gamemode: `unionrp`.
- Framework dependency: `union_framework` API `0.1.x`.
- Namespace: `UnionFramework.Jobs`.
- The server validates job eligibility, slot limits, and job changes.
- Salary payments belong to the economy module; jobs provide salary rules through a documented API.
