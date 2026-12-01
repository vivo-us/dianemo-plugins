# Contributing

## Setup

```sh
fnm use   # or nvm use: Node 26, from .nvmrc
npm ci
```

## Making a change

1. Branch from `master` as `feature/`, `bugfix/`, `hotfix/` or `chore/` plus a lowercase, hyphenated description (`feature/42-newegg-order-requests`). Title the PR as a Conventional Commits header, e.g. `feat(fedex): add pickup availability` (standard 2.4). Never name a branch `chore/release-…`: merging a PR from one publishes ([docs/releasing.md](docs/releasing.md)).
2. Make the change with tests in the package's `test/`, or the root `test/` for a rule every plugin must satisfy. Adding a plugin? Follow [`.claude/skills/writing-a-plugin`](.claude/skills/writing-a-plugin/SKILL.md): several repo-wide files must list it.
3. If it changes a published package, add a version plan: `npm run version-plan`, and commit the
   file it writes in `.nx/version-plans/`. A breaking change is `major`.
4. Run the checks CI runs:

   ```sh
   npm run format && npm run sort-imports && npm run lint && npm run check \
     && npm run license:check && npm run build && npm run test:unit && npm run test:types \
     && npm run pack:check && npm run readme:check
   ```

   Run `npm run exports` first if you added, moved or removed a file under a package's
   `src/requests/`.

5. Open a pull request using the template. It is squash-merged once CI passes and a code owner
   approves.

## License

By submitting a contribution you agree that it is licensed under the Apache License 2.0, as
section 5 of the license provides.
