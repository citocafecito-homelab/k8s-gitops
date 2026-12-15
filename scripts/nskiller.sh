## Script to force delete Kubernetes namespaces by removing finalizers
$NAMESPACES="$@"

kubectl delete namespace $NAMESPACES \
  --ignore-not-found \
  --wait=false


for ns in $NAMESPACES; do
  kubectl get namespace "$ns" -o json 2>/dev/null |
    python3 -c '
import json, sys
namespace = json.load(sys.stdin)
namespace["spec"]["finalizers"] = []
json.dump(namespace, sys.stdout)
' |
    kubectl replace --raw "/api/v1/namespaces/${ns}/finalize" -f -
done