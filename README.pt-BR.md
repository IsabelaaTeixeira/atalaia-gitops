# atalaia-gitops

[English](README.md) | **Português**

Estado desejado dos clusters do [Atalaia](https://github.com/IsabelaaTeixeira/atalaia). O Argo CD lê este repositório e aplica o que está aqui. Ninguém roda `kubectl apply`: para mudar um cluster, mude um arquivo.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `clusters/<cluster>` | A aplicação raiz e as regras que transformam pastas em aplicações |
| `platform/<componente>` | Helm chart, versão e valores de cada componente da plataforma |
| `policies` | O que o cluster recusa: imagens desconhecidas, pods sem time ou sem limite de memória e, em breve, imagens sem assinatura |
| `teams/<time>/<ambiente>` | Namespace, cota e limites padrão de um time |
| `services/<serviço>/<ambiente>` | Valores de um serviço e a versão do chart que ele usa |
| `services/<serviço>/<ambiente>/resources` | O que o serviço precisa além dele mesmo, como o banco |

## Mudanças comuns

| Para... | Mude |
|---|---|
| Publicar uma versão | `image.tag` no `values.yaml` do serviço |
| Voltar atrás | Reverta o commit |
| Adicionar um serviço | Crie a pasta dele com `service.yaml` e `values.yaml` |
| Adicionar um time | Crie a pasta dele com o namespace |

`make check` gera tudo e valida contra os esquemas do Kubernetes. A mesma verificação roda em todo pull request.

Para ver funcionando, rode `make local` no repositório da plataforma.

Nenhum segredo entra neste repositório. Ele guarda apenas referências: na AWS os valores ficarão no SSM Parameter Store, e no cluster local o CloudNativePG cria a senha do banco.
