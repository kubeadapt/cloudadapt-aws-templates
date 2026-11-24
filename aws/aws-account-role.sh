#!/usr/bin/env bash
# shellcheck disable=SC2016,SC2269,SC2317 # JSON in single quotes; the values block at the end is data
# Cloudadapt: the account role, by script. aws-account-role.sh 1.1.0. Generated; do not edit.
# Creates the same role as the template aws-account-role. Run it with --dry-run to see the commands.
# Save it as a file and run it with bash: it reads its values from the block at its end, as text.
set -euo pipefail

TRUSTED_ACCOUNT='099858267394'
TRUSTED_ROLE='cloudadapt-connector'
DRY_RUN=no
if [ "${1:-}" = --dry-run ]; then DRY_RUN=yes; fi

fail() {
  printf 'cloudadapt: %s\n' "$1" >&2
  exit 1
}
# name, value, rule, most characters, whether it may be empty
check() {
  if [ -z "$2" ]; then
    [ "$5" = yes ] || fail "$1 is empty"
    return 0
  fi
  [ "${#2}" -le "$4" ] || fail "$1 is longer than it may be"
  [[ $2 =~ $3 ]] || fail "$1 is not a value it may be"
}
run() {
  if [ "$DRY_RUN" = yes ]; then
    # On standard error, so that a command whose output is captured or dropped is still shown.
    printf 'would run: aws' >&2
    printf ' %q' "$@" >&2
    printf '\n' >&2
    if [ "$2" = create-policy ]; then printf '%s\n' '(the new policy)'; fi
  else
    aws "$@"
  fi
}

[[ $TRUSTED_ACCOUNT =~ ^[0-9]{12}$ ]] || fail 'this copy is not a released one: it names no account to trust'

# The values, from the block at the end of this file: read as text, never run.
SELF=${BASH_SOURCE[0]:-}
[ -f "$SELF" ] || fail 'save this script as a file and run it with bash'
AT=before
SEEN=' '
while IFS= read -r LINE || [ -n "$LINE" ]; do
  if [ "$AT" = before ]; then
    if [ "$LINE" = '# ---- values: the app fills these and nothing else; the script reads them as text ----' ]; then AT=in; fi
    continue
  fi
  if [ "$LINE" = '# ---- end of values ----' ]; then
    AT=after
    break
  fi
  case $LINE in
    *=*) ;;
    *) fail 'a line of the values is not a name and a value' ;;
  esac
  NAME=${LINE%%=*}
  VALUE=${LINE#*=}
  case $SEEN in *" $NAME "*) fail 'a value is given twice' ;; esac
  SEEN="$SEEN$NAME "
  case $NAME in
    ExternalIdStem) EXTERNAL_ID_STEM=$VALUE ;;
    PreviousExternalIdStem) PREVIOUS_EXTERNAL_ID_STEM=$VALUE ;;
    Reference) REFERENCE=$VALUE ;;
    RoleSuffix) ROLE_SUFFIX=$VALUE ;;
    RoleNamePrefix) ROLE_NAME_PREFIX=$VALUE ;;
    RolePath) ROLE_PATH=$VALUE ;;
    PermissionsBoundary) PERMISSIONS_BOUNDARY=$VALUE ;;
    AllowedRegions) ALLOWED_REGIONS=$VALUE ;;
    ExportBucket) EXPORT_BUCKET=$VALUE ;;
    ExportPrefix) EXPORT_PREFIX=$VALUE ;;
    ExportRegion) EXPORT_REGION=$VALUE ;;
    ExportKey) EXPORT_KEY=$VALUE ;;
    Tags) TAGS_GIVEN=$VALUE ;;
    NetworkLayout) NETWORK_LAYOUT=$VALUE ;;
    ClustersAndMachines) CLUSTERS_AND_MACHINES=$VALUE ;;
    CommitmentsHeld) COMMITMENTS_HELD=$VALUE ;;
    ResourceConfiguration) RESOURCE_CONFIGURATION=$VALUE ;;
    CostTotals) COST_TOTALS=$VALUE ;;
    InvoiceTotals) INVOICE_TOTALS=$VALUE ;;
    BillExport) BILL_EXPORT=$VALUE ;;
    UsageMetrics) USAGE_METRICS=$VALUE ;;
    *) fail 'a line of the values names none of them' ;;
  esac
done <"$SELF"
[ "$AT" = after ] || fail 'the values block is not whole'
for NAME in ExternalIdStem PreviousExternalIdStem Reference RoleSuffix RoleNamePrefix RolePath PermissionsBoundary AllowedRegions ExportBucket ExportPrefix ExportRegion ExportKey Tags NetworkLayout ClustersAndMachines CommitmentsHeld ResourceConfiguration CostTotals InvoiceTotals BillExport UsageMetrics; do
  case $SEEN in *" $NAME "*) ;; *) fail "$NAME is not given" ;; esac
done
# Every value is held to the rule its template parameter has, before anything is called.
check ExternalIdStem "${EXTERNAL_ID_STEM}" '^[A-Za-z0-9_-]{16,128}$' 128 no
check PreviousExternalIdStem "${PREVIOUS_EXTERNAL_ID_STEM}" '^[A-Za-z0-9_-]{16,128}$' 128 yes
check Reference "${REFERENCE}" '^[a-z2-7]{20}$' 20 yes
check RoleSuffix "${ROLE_SUFFIX}" '^[0-9a-f]{8}$' 8 no
check RoleNamePrefix "${ROLE_NAME_PREFIX}" '^[A-Za-z0-9_+=,.@-]{0,32}$' 32 yes
check RolePath "${ROLE_PATH}" '^/([A-Za-z0-9_+=,.@-]+/)*$' 512 no
check PermissionsBoundary "${PERMISSIONS_BOUNDARY}" '^arn:aws:iam::[0-9]{12}:policy/[A-Za-z0-9_+=,.@/-]+$' 2048 yes
check AllowedRegions "${ALLOWED_REGIONS}" '^[a-z]{2}(-[a-z]+)+-[0-9]{1,2}(,[a-z]{2}(-[a-z]+)+-[0-9]{1,2})*$' 612 yes
check ExportBucket "${EXPORT_BUCKET}" '^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$' 63 yes
check ExportPrefix "${EXPORT_PREFIX}" '^[A-Za-z0-9_-][A-Za-z0-9_.-]*(/[A-Za-z0-9_-][A-Za-z0-9_.-]*)*$' 128 yes
check ExportRegion "${EXPORT_REGION}" '^[a-z]{2}(-[a-z]+)+-[0-9]{1,2}$' 20 yes
check ExportKey "${EXPORT_KEY}" '^arn:aws:kms:[a-z0-9-]+:[0-9]{12}:key/[0-9a-f-]{36}$' 128 yes
check Tags "${TAGS_GIVEN}" '^[A-Za-z0-9_.:/+@-]{1,128}=[A-Za-z0-9_.:/+@-]{0,255}(,[A-Za-z0-9_.:/+@-]{1,128}=[A-Za-z0-9_.:/+@-]{0,255}){0,9}$' 3849 yes
check NetworkLayout "${NETWORK_LAYOUT}" '^(true|false)$' 5 no
check ClustersAndMachines "${CLUSTERS_AND_MACHINES}" '^(true|false)$' 5 no
check CommitmentsHeld "${COMMITMENTS_HELD}" '^(true|false)$' 5 no
check ResourceConfiguration "${RESOURCE_CONFIGURATION}" '^(true|false)$' 5 no
check CostTotals "${COST_TOTALS}" '^(true|false)$' 5 no
check InvoiceTotals "${INVOICE_TOTALS}" '^(true|false)$' 5 no
check BillExport "${BILL_EXPORT}" '^(true|false)$' 5 no
check UsageMetrics "${USAGE_METRICS}" '^(true|false)$' 5 no
case ",$TAGS_GIVEN" in *,[aA][wW][sS]:*) fail 'a tag key of the provider (aws:) cannot be set' ;; esac
if [ -n "$EXPORT_BUCKET" ]; then
  [ -n "$EXPORT_PREFIX" ] || fail 'only one named folder of the bucket is read'
  [ -n "$EXPORT_REGION" ] || fail 'the bucket needs its region'
fi

ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
[[ $ACCOUNT =~ ^[0-9]{12}$ ]] || fail 'the identity call named no account'
ROLE_NAME="${ROLE_NAME_PREFIX}Cloudadapt-${ROLE_SUFFIX}"
# Whether the role is there already: then only its trust changes; otherwise it is made.
if FOUND=$(aws iam get-role --role-name "$ROLE_NAME" --query Role.Arn --output text 2>&1); then
  MODE=update
else
  case $FOUND in
    *NoSuchEntity*) MODE=create ;;
    *) fail "the role $ROLE_NAME could not be read in this account" ;;
  esac
fi
# Changed only when run again without a reference, and only a role this script made: given a
# reference it is a new connection, which never takes over a role that is there.
if [ "$MODE" = update ]; then
  [ -z "$REFERENCE" ] || fail "the role $ROLE_NAME is in this account already: nothing was changed. Delete it, then run this again"
  MADE_BY=$(aws iam list-role-tags --role-name "$ROLE_NAME" --query "Tags[?Key=='cloudadapt:artifact'].Value" --output text) ||
    fail "the tags of the role $ROLE_NAME could not be read: nothing was changed"
  case $MADE_BY in
    aws-account-role.sh@*) ;;
    *) fail "the role $ROLE_NAME was not made by this script: nothing was changed" ;;
  esac
fi
if [ "$MODE" = create ]; then
  [ -n "$REFERENCE" ] || fail "the role $ROLE_NAME is not in this account, and a new one needs the connection's reference: disconnect this connection, then connect the account again"
  printf 'In account %s this creates the role %s%s.\n' "$ACCOUNT" "$ROLE_PATH" "$ROLE_NAME"
else
  printf 'In account %s this changes the trust of the role %s%s, and nothing else.\n' "$ACCOUNT" "$ROLE_PATH" "$ROLE_NAME"
fi
printf 'The role trusts Cloudadapt: the account %s, its role %s, with your external id.\n' "$TRUSTED_ACCOUNT" "$TRUSTED_ROLE"
if [ -n "$PREVIOUS_EXTERNAL_ID_STEM" ]; then
  printf 'Until the new one works, it accepts the previous external id too.\n'
fi
if [ "$MODE" = create ]; then
  printf 'It reads only what is switched on below, and denies reads of secrets, personal data and content.\n'
  printf '  %-22s %s\n' NetworkLayout "$NETWORK_LAYOUT"
  printf '  %-22s %s\n' ClustersAndMachines "$CLUSTERS_AND_MACHINES"
  printf '  %-22s %s\n' CommitmentsHeld "$COMMITMENTS_HELD"
  printf '  %-22s %s\n' ResourceConfiguration "$RESOURCE_CONFIGURATION"
  printf '  %-22s %s\n' CostTotals "$COST_TOTALS"
  printf '  %-22s %s\n' InvoiceTotals "$INVOICE_TOTALS"
  printf '  %-22s %s\n' BillExport "$BILL_EXPORT"
  printf '  %-22s %s\n' UsageMetrics "$USAGE_METRICS"
fi
if [ "$DRY_RUN" = no ]; then
  printf 'Type yes to %s it: ' "$MODE"
  read -r answer
  [ "$answer" = yes ] || fail 'nothing was changed'
fi

REGION_CONDITION=''
if [ -n "$ALLOWED_REGIONS" ]; then
  REGION_CONDITION=",\"Condition\":{\"StringEquals\":{\"aws:RequestedRegion\":[\"${ALLOWED_REGIONS//,/\",\"}\"]}}"
fi
STATEMENTS=()
DENIES=()
add() { STATEMENTS+=("$1"); }
deny() { DENIES+=("$1"); }
add '{"Sid":"SignInCheck","Effect":"Allow","Action":"organizations:DescribeOrganization","Resource":"*"}'
if [ "${NETWORK_LAYOUT}" = true ]; then add '{"Sid":"NetworkLayout","Effect":"Allow","Action":["ec2:DescribeRegions","ec2:DescribeVpcs","ec2:DescribeSubnets","ec2:DescribeRouteTables","ec2:DescribeNatGateways","ec2:DescribeInternetGateways","ec2:DescribeEgressOnlyInternetGateways","ec2:DescribeVpcEndpoints","ec2:DescribeVpcPeeringConnections","ec2:DescribeNetworkInterfaces","ec2:DescribeAddresses","ec2:DescribeManagedPrefixLists","ec2:GetManagedPrefixListEntries","elasticloadbalancing:DescribeLoadBalancers"],"Resource":"*"'"${REGION_CONDITION}"'}'; fi
if [ "${NETWORK_LAYOUT}" = true ]; then add '{"Sid":"NetworkLayoutOnReference","Effect":"Allow","Action":["ec2:DescribeTransitGatewayVpcAttachments","ec2:DescribeTransitGateways","ec2:DescribeTransitGatewayRouteTables","ec2:SearchTransitGatewayRoutes","ec2:DescribeVpnGateways","elasticloadbalancing:DescribeLoadBalancerAttributes","elasticloadbalancing:DescribeTargetGroups","elasticloadbalancing:DescribeTargetGroupAttributes","network-firewall:ListFirewalls","network-firewall:DescribeFirewall"],"Resource":"*"'"${REGION_CONDITION}"'}'; fi
if [ "${CLUSTERS_AND_MACHINES}" = true ]; then add '{"Sid":"ClustersAndMachines","Effect":"Allow","Action":["eks:ListClusters","eks:DescribeCluster","eks:ListNodegroups","eks:DescribeNodegroup","eks:ListFargateProfiles","eks:DescribeFargateProfile","ec2:DescribeInstances","ec2:DescribeVolumes","ec2:DescribeInstanceTypes","ec2:DescribeAvailabilityZones","ec2:DescribeCapacityReservations","autoscaling:DescribeAutoScalingGroups"],"Resource":"*"'"${REGION_CONDITION}"'}'; fi
if [ "${COMMITMENTS_HELD}" = true ]; then add '{"Sid":"CommitmentsHeld","Effect":"Allow","Action":["ec2:DescribeReservedInstances","ec2:DescribeReservedInstancesModifications","rds:DescribeReservedDBInstances","elasticache:DescribeReservedCacheNodes","es:DescribeReservedInstances","redshift:DescribeReservedNodes","memorydb:DescribeReservedNodes"],"Resource":"*"'"${REGION_CONDITION}"'}'; fi
if [ "${COMMITMENTS_HELD}" = true ]; then add '{"Sid":"SavingsPlansHeld","Effect":"Allow","Action":["savingsplans:DescribeSavingsPlans","savingsplans:DescribeSavingsPlanRates"],"Resource":"*"}'; fi
if [ "${COST_TOTALS}" = true ]; then add '{"Sid":"CostTotals","Effect":"Allow","Action":["ce:GetCostAndUsage","ce:GetCostForecast","ce:GetSavingsPlansUtilization","ce:GetSavingsPlansUtilizationDetails","ce:GetSavingsPlansCoverage","ce:GetReservationUtilization","ce:GetReservationCoverage","ce:GetSavingsPlansPurchaseRecommendation","ce:GetReservationPurchaseRecommendation","ce:GetAnomalies"],"Resource":"*"}'; fi
if [ "${INVOICE_TOTALS}" = true ]; then add '{"Sid":"InvoiceTotals","Effect":"Allow","Action":"invoicing:ListInvoiceSummaries","Resource":"*"}'; fi
if [ "${BILL_EXPORT}" = true ]; then add '{"Sid":"ExportsFind","Effect":"Allow","Action":["bcm-data-exports:ListExports","bcm-data-exports:GetExport","bcm-data-exports:ListExecutions","cur:DescribeReportDefinitions"],"Resource":"*"}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then add '{"Sid":"ExportInPlaceObjects","Effect":"Allow","Action":["s3:GetObject","s3:GetObjectVersion"],"Resource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'/'"${EXPORT_PREFIX}"'/*"]}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then add '{"Sid":"ExportInPlaceList","Effect":"Allow","Action":"s3:ListBucket","Resource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'"],"Condition":{"StringLike":{"s3:prefix":["'"${EXPORT_PREFIX}"'/*"]}}}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then add '{"Sid":"ExportInPlaceBucket","Effect":"Allow","Action":"s3:GetBucketLocation","Resource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'"]}'; fi
if [ -n "${EXPORT_BUCKET}" ] && [ -n "${EXPORT_KEY}" ]; then add '{"Sid":"ExportInPlaceKey","Effect":"Allow","Action":"kms:Decrypt","Resource":["'"${EXPORT_KEY}"'"],"Condition":{"StringEquals":{"kms:ViaService":"s3.'"${EXPORT_REGION}"'.amazonaws.com"}}}'; fi
if [ "${USAGE_METRICS}" = true ]; then add '{"Sid":"UsageMetrics","Effect":"Allow","Action":["cloudwatch:GetMetricData","cloudwatch:ListMetrics"],"Resource":"*"'"${REGION_CONDITION}"'}'; fi
deny '{"Sid":"DenyReadsOfSecretsAndData","Effect":"Deny","Action":["ec2:DescribeVpnConnections","ec2:DescribeInstanceAttribute","ec2:DescribeLaunchTemplateVersions","ec2:DescribeSpotFleetRequests","ec2:DescribeSpotInstanceRequests","autoscaling:DescribeLaunchConfigurations","lambda:ListFunctions","lambda:ListVersionsByFunction","lambda:GetFunctionConfiguration","lambda:GetFunction","ecs:DescribeTaskDefinition","ecs:DescribeTasks","cloudformation:DescribeStacks","cloudformation:GetTemplate","directconnect:DescribeVirtualInterfaces","cognito-idp:ListUsers","sns:ListSubscriptions","sagemaker:Describe*","glue:GetJobRuns","codebuild:BatchGetProjects","batch:DescribeJobDefinitions","cloudtrail:LookupEvents","s3:GetObjectTorrent","s3:GetObjectVersionTorrent","s3:ListBucketVersions","ssm:GetParameter*","secretsmanager:GetSecretValue","cognito-idp:DescribeUserPoolClient","glue:GetConnection*","ec2:GetPasswordData","ec2:GetConsoleOutput","dynamodb:GetItem","dynamodb:Query","dynamodb:Scan","logs:GetLogEvents","logs:FilterLogEvents","sqs:ReceiveMessage","kinesis:GetRecords","athena:GetQueryResults","ecr:BatchGetImage","codecommit:GetFile","dynamodb:BatchGetItem","dynamodb:PartiQLSelect","dynamodb:GetRecords","account:GetAlternateContact","account:GetPrimaryEmail","account:GetContactInformation","iam:List*","iam:GetLoginProfile","route53:List*","config:SelectResourceConfig","config:BatchGetResourceConfig","config:GetResourceConfigHistory","config:SelectAggregateResourceConfig","config:BatchGetAggregateResourceConfig","config:GetAggregateResourceConfig","tag:GetResources","amplify:ListApps","amplify:GetApp","amplify:GetBranch","amplify:ListBranches","apprunner:DescribeService","elasticbeanstalk:DescribeConfigurationSettings","codebuild:BatchGetBuilds","batch:DescribeJobs","sagemaker:DescribeModel","sagemaker:DescribeNotebookInstanceLifecycleConfig","elasticmapreduce:DescribeCluster","elasticmapreduce:ListSteps","elasticmapreduce:DescribeStep","elasticmapreduce:ListBootstrapActions","glue:GetJob","glue:GetJobs","states:DescribeExecution","states:GetExecutionHistory","states:DescribeStateMachine","ssm:ListCommands","ssm:ListCommandInvocations","ssm:GetCommandInvocation","ssm:GetDocument","rds:DownloadDBLogFilePortion","apigateway:GET","kafkaconnect:DescribeConnector","kafkaconnect:DescribeConnectorOperation","lambda:GetLayerVersion","eks:DescribeAddon","ec2:DescribeLaunchTemplates","ec2:DescribePrincipalIdFormat","ec2:DescribeBundleTasks","ec2:DescribeConversionTasks","ec2:DescribeImportImageTasks","ec2:DescribeImportSnapshotTasks","ec2:DescribeImageAttribute","autoscaling:DescribeLifecycleHooks","elasticloadbalancing:DescribeListeners","elasticloadbalancing:DescribeRules","elasticloadbalancing:DescribeWebACLAssociation"],"Resource":"*"}'
if ! [ -n "${EXPORT_BUCKET}" ]; then deny '{"Sid":"DenyObjectReads","Effect":"Deny","Action":["s3:GetObject","s3:GetObjectVersion"],"Resource":"*"}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then deny '{"Sid":"DenyObjectReadsOutsideExport","Effect":"Deny","Action":["s3:GetObject","s3:GetObjectVersion"],"NotResource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'/'"${EXPORT_PREFIX}"'/*"]}'; fi
if ! [ -n "${EXPORT_BUCKET}" ]; then deny '{"Sid":"DenyBucketListing","Effect":"Deny","Action":"s3:ListBucket","Resource":"*"}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then deny '{"Sid":"DenyBucketListingOutsideExport","Effect":"Deny","Action":"s3:ListBucket","NotResource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'"]}'; fi
if [ -n "${EXPORT_BUCKET}" ]; then deny '{"Sid":"DenyListingAboveExportFolder","Effect":"Deny","Action":"s3:ListBucket","Resource":["arn:aws:s3:::'"${EXPORT_BUCKET}"'"],"Condition":{"StringNotLike":{"s3:prefix":["'"${EXPORT_PREFIX}"'/*"]}}}'; fi
POLICY="{\"Version\":\"2012-10-17\",\"Statement\":[$(IFS=,; printf '%s' "${STATEMENTS[*]}")]}"
DENY_POLICY="{\"Version\":\"2012-10-17\",\"Statement\":[$(IFS=,; printf '%s' "${DENIES[*]}")]}"
TRUST='{"Version":"2012-10-17","Statement":[{"Sid":"Assume","Effect":"Allow","Principal":{"AWS":"arn:aws:iam::099858267394:root"},"Action":"sts:AssumeRole","Condition":{"StringEquals":{"sts:ExternalId":"'"${EXTERNAL_ID_STEM}"'.'"${ACCOUNT}"'"},"ArnEquals":{"aws:PrincipalArn":"arn:aws:iam::099858267394:role/cloudadapt-connector"}}},{"Sid":"SessionAttributes","Effect":"Allow","Principal":{"AWS":"arn:aws:iam::099858267394:root"},"Action":["sts:SetSourceIdentity","sts:TagSession"],"Condition":{"ArnEquals":{"aws:PrincipalArn":"arn:aws:iam::099858267394:role/cloudadapt-connector"}}}]}'
if [ -n "$PREVIOUS_EXTERNAL_ID_STEM" ]; then TRUST='{"Version":"2012-10-17","Statement":[{"Sid":"Assume","Effect":"Allow","Principal":{"AWS":"arn:aws:iam::099858267394:root"},"Action":"sts:AssumeRole","Condition":{"StringEquals":{"sts:ExternalId":["'"${EXTERNAL_ID_STEM}"'.'"${ACCOUNT}"'","'"${PREVIOUS_EXTERNAL_ID_STEM}"'.'"${ACCOUNT}"'"]},"ArnEquals":{"aws:PrincipalArn":"arn:aws:iam::099858267394:role/cloudadapt-connector"}}},{"Sid":"SessionAttributes","Effect":"Allow","Principal":{"AWS":"arn:aws:iam::099858267394:root"},"Action":["sts:SetSourceIdentity","sts:TagSession"],"Condition":{"ArnEquals":{"aws:PrincipalArn":"arn:aws:iam::099858267394:role/cloudadapt-connector"}}}]}'; fi
if [ "$MODE" = update ]; then
  run iam update-assume-role-policy --role-name "$ROLE_NAME" --policy-document "$TRUST"
  printf 'Done: the trust of arn:aws:iam::%s:role%s%s\n' "$ACCOUNT" "$ROLE_PATH" "$ROLE_NAME"
  exit 0
fi
TAGS=("Key=cloudadapt:reference,Value=${REFERENCE}" "Key=cloudadapt:artifact,Value=aws-account-role.sh@1.1.0")
# Your own tags, on the role and on every policy: an organization that requires a tag of its own on a
# new policy is answered here, which a template cannot do (it gives its policies no tags).
if [ -n "$TAGS_GIVEN" ]; then
  IFS=, read -r -a GIVEN <<<"$TAGS_GIVEN"
  for T in "${GIVEN[@]}"; do
    TAGS+=("Key=${T%%=*},Value=${T#*=}")
  done
fi

# On any failure, what this run created is deleted, the role first.
MADE_POLICIES=()
ATTACHED=()
MADE_ROLE=no
PUT_READS=no
# shellcheck disable=SC2329 # run by the trap below
undo() {
  if [ "$DRY_RUN" = yes ] || { [ "$MADE_ROLE" = no ] && [ -z "${MADE_POLICIES[*]:-}" ]; }; then return 0; fi
  printf 'cloudadapt: %s\n' 'stopped; deleting what this run created' >&2
  if [ "$PUT_READS" = yes ]; then aws iam delete-role-policy --role-name "$ROLE_NAME" --policy-name cloudadapt-read || true; fi
  for A in ${ATTACHED[@]+"${ATTACHED[@]}"}; do aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn "$A" || true; done
  if [ "$MADE_ROLE" = yes ]; then aws iam delete-role --role-name "$ROLE_NAME" || true; fi
  for A in ${MADE_POLICIES[@]+"${MADE_POLICIES[@]}"}; do aws iam delete-policy --policy-arn "$A" || true; done
}
trap 'STATUS=$?; if [ "$STATUS" -ne 0 ]; then undo; fi' EXIT

# The policies first, the deny-list's before the others, then the role.
DENIES_ARN=$(run iam create-policy --policy-name "Cloudadapt-${ROLE_SUFFIX}-denies" --path "$ROLE_PATH" --policy-document "$DENY_POLICY" --tags "${TAGS[@]}" --query Policy.Arn --output text)
MADE_POLICIES+=("$DENIES_ARN")
WIDE_ARNS=()
if [ "$RESOURCE_CONFIGURATION" = true ]; then
  WIDE="{\"Version\":\"2012-10-17\",\"Statement\":[$(printf '%s' '{"Sid":"ResourceConfiguration1","Effect":"Allow","Action":["ec2:DescribeAccountAttributes","ec2:DescribeAggregateIdFormat","ec2:DescribeApplicationStatus","ec2:DescribeApplicationStatusCheckAssociations","ec2:DescribeApplicationStatusChecks","ec2:DescribeAvailabilityZones","ec2:DescribeCapacityBlockExtensionHistory","ec2:DescribeCapacityBlockExtensionOfferings","ec2:DescribeCapacityBlockOfferings","ec2:DescribeCapacityBlockStatus","ec2:DescribeCapacityBlocks","ec2:DescribeCapacityManagerDataExports","ec2:DescribeCapacityReservationBillingRequests","ec2:DescribeCapacityReservationCancellationQuotes","ec2:DescribeCapacityReservationDateChangeQuotes","ec2:DescribeCapacityReservationFleets","ec2:DescribeCapacityReservationTopology","ec2:DescribeCapacityReservations","ec2:DescribeClassicLinkInstances","ec2:DescribeElasticGpus","ec2:DescribeExportImageTasks","ec2:DescribeExportTasks","ec2:DescribeFastLaunchImages","ec2:DescribeFastSnapshotRestores","ec2:DescribeFleetHistory","ec2:DescribeFleetInstances","ec2:DescribeFleets","ec2:DescribeFpgaImageAttribute","ec2:DescribeFpgaImages","ec2:DescribeHostReservationOfferings","ec2:DescribeHostReservations","ec2:DescribeHosts","ec2:DescribeIamInstanceProfileAssociations","ec2:DescribeIdFormat","ec2:DescribeImageReferences","ec2:DescribeImageUsageReportEntries","ec2:DescribeImageUsageReports","ec2:DescribeImages","ec2:DescribeInstanceCreditSpecifications","ec2:DescribeInstanceEventNotificationAttributes","ec2:DescribeInstanceEventWindows","ec2:DescribeInstanceImageMetadata","ec2:DescribeInstanceSqlHaHistoryStates","ec2:DescribeInstanceSqlHaStates","ec2:DescribeInstanceStatus","ec2:DescribeInstanceTopology","ec2:DescribeInstanceTypeOfferings","ec2:DescribeInstanceTypes","ec2:DescribeInstances","ec2:DescribeKeyPairs","ec2:DescribeLockedSnapshots","ec2:DescribePlacementGroups","ec2:DescribeRegions","ec2:DescribeReplaceRootVolumeTasks","ec2:DescribeReservedInstances","ec2:DescribeReservedInstancesListings","ec2:DescribeReservedInstancesModifications","ec2:DescribeReservedInstancesOfferings","ec2:DescribeScheduledInstanceAvailability","ec2:DescribeScheduledInstances","ec2:DescribeSnapshotAttribute","ec2:DescribeSnapshotTierStatus","ec2:DescribeSnapshots","ec2:DescribeSpotDatafeedSubscription","ec2:DescribeSpotFleetInstances","ec2:DescribeSpotFleetRequestHistory","ec2:DescribeSpotPriceHistory","ec2:DescribeStoreImageTasks","ec2:DescribeTags","ec2:DescribeVolumeAttribute","ec2:DescribeVolumeStatus","ec2:DescribeVolumes","ec2:DescribeVolumesModifications","ec2:ListImagesInRecycleBin","ec2:ListSnapshotsInRecycleBin","ec2:ListVolumesInRecycleBin","autoscaling:DescribeAccountLimits","autoscaling:DescribeAccountSettings","autoscaling:DescribeAdjustmentTypes","autoscaling:DescribeAutoScalingGroups","autoscaling:DescribeAutoScalingInstances","autoscaling:DescribeAutoScalingNotificationTypes","autoscaling:DescribeInstanceRefreshes","autoscaling:DescribeLifecycleHookTypes","autoscaling:DescribeLoadBalancerTargetGroups","autoscaling:DescribeLoadBalancers","autoscaling:DescribeMetricCollectionTypes","autoscaling:DescribeNotificationConfigurations","autoscaling:DescribePolicies","autoscaling:DescribeScalingActivities","autoscaling:DescribeScalingProcessTypes","autoscaling:DescribeScheduledActions","autoscaling:DescribeTags","autoscaling:DescribeTerminationPolicyTypes","autoscaling:DescribeTrafficSources","autoscaling:DescribeWarmPool","elasticloadbalancing:DescribeAccountLimits","elasticloadbalancing:DescribeCapacityReservation","elasticloadbalancing:DescribeInstanceHealth","elasticloadbalancing:DescribeListenerAttributes","elasticloadbalancing:DescribeListenerCertificates","elasticloadbalancing:DescribeLoadBalancerAttributes","elasticloadbalancing:DescribeLoadBalancerPolicies","elasticloadbalancing:DescribeLoadBalancerPolicyTypes","elasticloadbalancing:DescribeLoadBalancers","elasticloadbalancing:DescribeSSLPolicies","elasticloadbalancing:DescribeTags","elasticloadbalancing:DescribeTargetGroupAttributes","elasticloadbalancing:DescribeTargetGroups","elasticloadbalancing:DescribeTargetHealth","elasticloadbalancing:DescribeTrustStoreAssociations","elasticloadbalancing:DescribeTrustStoreRevocations","elasticloadbalancing:DescribeTrustStores"],"Resource":"*"'"${REGION_CONDITION}"'}')]}"
  ARN=$(run iam create-policy --policy-name "Cloudadapt-${ROLE_SUFFIX}-wide-1" --path "$ROLE_PATH" --policy-document "$WIDE" --tags "${TAGS[@]}" --query Policy.Arn --output text)
  MADE_POLICIES+=("$ARN")
  WIDE_ARNS+=("$ARN")
fi
BOUNDARY=()
if [ -n "$PERMISSIONS_BOUNDARY" ]; then BOUNDARY=(--permissions-boundary "$PERMISSIONS_BOUNDARY"); fi
run iam create-role --role-name "$ROLE_NAME" --path "$ROLE_PATH" --max-session-duration 3600 \
  --description "Cloudadapt read access, reference ${REFERENCE}, aws-account-role.sh 1.1.0, https://github.com/kubeadapt/cloudadapt-aws-templates" \
  --assume-role-policy-document "$TRUST" --tags "${TAGS[@]}" \
  ${BOUNDARY[@]+"${BOUNDARY[@]}"} >/dev/null
MADE_ROLE=yes
# The deny-list before any read.
run iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn "$DENIES_ARN"
ATTACHED+=("$DENIES_ARN")
run iam put-role-policy --role-name "$ROLE_NAME" --policy-name cloudadapt-read --policy-document "$POLICY"
PUT_READS=yes
for A in ${WIDE_ARNS[@]+"${WIDE_ARNS[@]}"}; do
  run iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn "$A"
  ATTACHED+=("$A")
done
printf 'Done: arn:aws:iam::%s:role%s%s\n' "$ACCOUNT" "$ROLE_PATH" "$ROLE_NAME"
exit 0

# ---- values: the app fills these and nothing else; the script reads them as text ----
ExternalIdStem=${ExternalIdStem}
PreviousExternalIdStem=${PreviousExternalIdStem}
Reference=${Reference}
RoleSuffix=${RoleSuffix}
RoleNamePrefix=${RoleNamePrefix}
RolePath=${RolePath}
PermissionsBoundary=${PermissionsBoundary}
AllowedRegions=${AllowedRegions}
ExportBucket=${ExportBucket}
ExportPrefix=${ExportPrefix}
ExportRegion=${ExportRegion}
ExportKey=${ExportKey}
Tags=${Tags}
NetworkLayout=${NetworkLayout}
ClustersAndMachines=${ClustersAndMachines}
CommitmentsHeld=${CommitmentsHeld}
ResourceConfiguration=${ResourceConfiguration}
CostTotals=${CostTotals}
InvoiceTotals=${InvoiceTotals}
BillExport=${BillExport}
UsageMetrics=${UsageMetrics}
# ---- end of values ----
