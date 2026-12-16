# NCAR Spack Recipes

Cluster recipes for deploying the NSF NCAR HPC software stacks with
[spacklot](https://github.com/neumanbrett/spacklot). These recipes were split out
of [ncar-spack](https://github.com/NCAR/ncar-spack) (`clusters/` and `templates/`,
with full history), so that recipes for all NCAR systems are managed separately
from the deployment tooling.

## How the repositories fit together

| Repository | Role |
|---|---|
| spacklot | Deployment tooling (`deploy`, `install_packages`, `publish`, ...) |
| **ncar-spack-recipes** | Starting point for a new stack version on each system |
| csg-spack-fork / csg-spack-packages | Spack and builtin package repo used by deployments |
| spack-derecho, spack-gust, ... | Published environment of each live version (one branch per version) |

A recipe is read once, when `deploy` creates a new version. Changes made to a
deployment afterwards (in its build environment) are published to the
`spack-<system>` repo, and must be brought back here by hand if the next version
should have them (`bin/templatize_yaml` in the build environment helps).

## Layout

```
deploy.cfg      collection settings (production user, GPG keys, Spack forks)
templates/      NCAR module and compiler templates, shared by all systems
<system>/       one recipe per system: main.cfg, spack.yaml, packages.cfg,
                constraints.cfg, includes/, postprocess/, templates -> ../templates
```

Systems share files through relative symlinks (e.g., every `gust` file links to
`derecho`). spacklot's `deploy` dereferences them when it copies the recipe.

## Deploying

```bash
cd /path/to/spacklot
git clone git@github.com:NCAR/ncar-spack-recipes.git clusters/ncar

./deploy -c ncar gust                       # test deployment
./deploy -c ncar --production derecho       # production (as csgteam)
```

See `deploy.cfg` for the GPG key flag needed when deploying as csgteam.

## Branches: gust as the test system for derecho

Gust and derecho share one recipe, so a change tested on gust is the same change
derecho receives.

- `main` is what production deployments are made from once a stack version is
  settled.
- While a new stack version is being built and tested, work on a branch named for
  that version (e.g., `26.10`, matching `SPACKLOT_CLUSTER_VERSION`), and check it
  out in `clusters/ncar` for test and production deploys of that version
  (including `common`). Merge it into `main` when the version is released.
- Make other changes on a feature branch (e.g., `cpe-26.03`), check it out in
  `clusters/ncar`, and deploy it on gust.
- Once validated, merge the branch into `main` (or the open version branch) and
  deploy or update derecho.
- Commit derecho hotfixes to `main`, then merge `main` into open feature and
  version branches.

Keep gust-only settings to genuine hardware or site differences, using the
existing `host=gust` filters in `packages.cfg`/`constraints.cfg` and
`$SPACKLOT_DEPLOYMENT_NAME` checks in `main.cfg`.
