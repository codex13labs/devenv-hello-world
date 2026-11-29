# Observed resource measurements

These numbers describe one E1.2 verification run. They are evidence, not a
hardware guarantee or a replacement for the practical recommendations in
DevEnv Doctor.

## Environment and method

- Debian 13.6 on WSL 2, x86_64, 7.6 GiB available to the Linux VM
- Docker Engine 29.7.2 and Compose 5.5.0
- Node.js 26.13.1 development image and MySQL 8.4.8
- source revision family: E1.2 feature branch based on `v0.1.0-rc.1`
- isolated project: fresh dependency and database volumes
- image build: `docker build --no-cache`; the pinned base image was already in
  the local engine, while project instructions and package downloads were not
  reused

## Results

| Measurement                                      | Observed result |
| ------------------------------------------------ | --------------- |
| Development image no-cache build                 | 48.4 s          |
| Fresh Compose stack to running/healthy           | 19.6 s          |
| Frozen dependency installation into empty volume | 5.5 s           |
| Stopped stack to running/healthy                 | 6.6 s           |
| Recreate after ordinary `down`, preserving DB    | 7.0 s           |
| Development image logical size                   | 207 MiB         |
| Installed dependency volume                      | 150 MiB         |
| Initialized MySQL volume                         | 209 MiB         |
| Development container runtime memory             | 248 MiB         |
| MySQL runtime memory                             | 491 MiB         |

The memory snapshot was collected once with the application running and the
database healthy; CPU was not under sustained load. Peak build/test usage will
be higher. Network speed, CPU architecture, engine storage driver, antivirus,
base-image cache, and package mirrors materially affect timing.

The test set the counter to `17`, then verified that it remained `17` after
`compose stop/start` and after `compose down` followed by recreation with the
same named volume. Final cleanup removed only the isolated containers, network,
volumes, and two task-owned image tags.

## Threshold interpretation

Doctor treats 4 GiB installed RAM as technical viability and 20 GiB free disk
as the practical disk recommendation for builds, images, volumes, and evidence.
It recommends at least 8 GiB installed RAM for a comfortable WSL/VS Code and
container workflow. Available memory is reported separately from installed
memory; neither is inferred from one successful run.
