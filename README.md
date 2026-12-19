# Rui — infraestrutura inicial de testes

Rascunho para revisão: duas tabelas DynamoDB on-demand, exclusivas para dados fictícios, e um documento de política IAM limitado a essas tabelas. Não cria produção, principal IAM, credenciais, bucket de estado ou registros iniciais. Não foi aplicado nem validado com Terraform. É necessário revisar permissões efetivas e testar o fluxo na AWS antes de considerá-lo seguro.

Região padrão: us-east-1 (Virgínia). A criptografia usa a chave de propriedade da AWS para DynamoDB, sem cobrança separada de chave ou requisições KMS. No provider Terraform, `enabled = false` escolhe essa chave; não desliga a criptografia em repouso. A versão anterior selecionava a chave KMS gerenciada pela AWS. Isso foi ajustado antes de qualquer provisionamento. A escolha de chave para produção será avaliada separadamente.

Exemplo de custo, não previsão: para 100 mil unidades de leitura e 10 mil unidades de escrita on-demand mensais somadas entre as tabelas, usando US$ 0,125 e US$ 0,625 por milhão, o custo seria US$ 0,01875; armazenamento, S3, impostos, câmbio e outros serviços não estão incluídos. Transações e itens maiores podem consumir mais de uma unidade por operação. A franquia permanente de 25 GB de armazenamento DynamoDB Standard é compartilhada conforme as regras da AWS; as 25 unidades de leitura e escrita gratuitas referem-se à capacidade provisionada, não ao consumo on-demand. Valores precisam ser revistos antes do provisionamento: https://aws.amazon.com/dynamodb/pricing/ e https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/encryption.usagenotes.html.

## Como funciona

Terraform compara a configuração desejada com o estado e os recursos remotos. `init` prepara o backend e provedor; `fmt` formata; `validate` verifica a configuração; `plan` apresenta mudanças; `apply` as executa. Não execute apply sem aprovação expressa. O estado pode conter dados sensíveis: mantenha-o fora do Git e de artefatos públicos.

## Estado remoto

O backend S3 precisa de um bucket previamente criado e protegido, versionamento habilitado, acesso restrito e bloqueio público. Não há bootstrap automático neste pacote. Prepare um arquivo privado `backend.hcl` fora do versionamento com bucket, key, region e `use_lockfile = true`. O objeto de lock e o de estado exigem permissões S3 específicas. Habilite recuperação de versões e teste o procedimento; não armazene credenciais no arquivo de configuração. Custos de S3 e chamadas se aplicam. Avalie a conta e região antes de criar o bucket. A infraestrutura de teste é independente das futuras tabelas de produção.

## Após definir conta, região e backend

1. Instale Terraform e configure credenciais AWS temporárias para administração. A confirmação de conta no provider não substitui a conferência da identidade e da conta do backend S3.
2. `terraform init -backend-config=backend.hcl`
3. `terraform fmt -check` e `terraform validate`.
4. `terraform plan -var='aws_region=REGIAO' -var='aws_account_id=CONTA'` e revise recursos, conta, região e custos. Não grave o plano em local público.
5. Somente após aprovação, aplique o plano com credenciais administrativas. As tabelas criadas são apenas para testes, sem PITR; não use dados reais.

## Acesso de testes e execução

O output `test_policy_json` é um documento para revisão, não é uma política anexada. Um administrador deve concedê-lo a uma identidade dedicada que assuma uma role temporária e não possua outras permissões capazes de acessar produção. Uma política Allow isolada não revoga permissões recebidas por outros caminhos. Avalie as permissões efetivas, inclusive políticas de recurso, e confirme o isolamento. As operações de transação são autorizadas pelas ações dos itens envolvidos; confirme todas as ações na documentação AWS e teste o fluxo antes de delegar. Não conceda permissão de administrar tabelas ao executor de testes.

Antes do teste, um administrador deve inserir na tabela de identidade de teste um item `pk=SYSTEM`, `sk=RESTORE_EPOCH`, `epoch` de tipo string e não vazio, com condição para não sobrescrever item existente. O valor pode ser um identificador aleatório; preservá-lo durante os testes. Esse item não é gerenciado pelo Terraform.

No backend, configure `RUI_TEST_CONFIRM=ISOLATED_TABLES_ONLY`, `RUI_TEST_DATA_TABLE`, `RUI_TEST_IDENTITY_TABLE`, `RUI_TEST_AWS_REGION`, `RUI_TEST_AWS_KEY_ID`, `RUI_TEST_AWS_SECRET_KEY` e `RUI_TEST_AWS_SESSION_TOKEN` com os valores da sessão temporária dedicada. Não grave nem compartilhe credenciais. Execute `go test -tags=integration -run TestIntegrationPeriod -v ./internal/persistence/dynamo`. O teste imprime a partição sintética e tenta limpar os itens; uma interrupção pode deixá-los órfãos. Registre a partição e remova somente itens dessa partição nas tabelas de teste, se necessário, sem apagar o item de época. Confirme sempre conta, região e tabelas antes de executar ou limpar.

O teste depende de credenciais explícitas nessas variáveis, e não usa automaticamente o perfil padrão AWS. Ele cobre apenas períodos e idempotência. O uso na mesma conta tem menos isolamento do que contas separadas. Não existe garantia de custo zero: leituras, escritas, armazenamento e serviços auxiliares podem gerar cobrança. Orçamento e alertas devem ser preparados para a conta; não são um limite rígido.

## Pendências

- Escolher região e informar conta; revisar custos com preços vigentes e volumes.
- Preparar bucket de estado e seu acesso; gerar lockfile do provedor em ambiente conectado.
- Criar role temporária com confiança e permissões definidas após conhecer o método de acesso do executor.
- Validar política e testes de integração reais; conferir limpeza e falhas.
- Planejar tabelas de produção, backup, recuperação, exclusão, Cognito, PWA, API, monitoramento e CI/CD em etapas separadas.
