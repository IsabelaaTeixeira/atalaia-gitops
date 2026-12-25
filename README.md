# atalaia-gitops

**English** | [Português](README.pt-BR.md)

Desired state of the [Atalaia](https://github.com/IsabelaaTeixeira/atalaia) clusters. Argo CD reads this repository and applies what is here. Nobody runs `kubectl apply`: to change a cluster, change a file.

## Layout

| Path | Contents |
|---|---|
| `clusters/<cluster>` | The root application and the rules that turn folders into applications |
| `platform/<component>` | Helm chart, version and values of each platform component |
| `policies` | What the cluster refuses: unknown images, pods without a team or a memory limit, and soon unsigned images |
| `teams/<team>/<environment>` | Namespace, quota and default limits of a team |
| `services/<service>/<environment>` | Values of a service, and the chart version it uses |
| `services/<service>/<environment>/resources` | What the service needs besides itself, such as its database |

## Common changes

| To... | Change |
|---|---|
| Deploy a version | `image.tag` in the service's `values.yaml` |
| Roll back | Revert the commit |
| Add a service | Create its folder with `service.yaml` and `values.yaml` |
| Add a team | Create its folder with the namespace |

`make check` renders everything and validates it against the Kubernetes schemas. The same check runs on every pull request.

To see it working, run `make local` in the platform repository.

No secret goes into this repository. It holds only references: on AWS the values will live in SSM Parameter Store, and in the local cluster CloudNativePG creates the database password.
