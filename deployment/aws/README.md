# Run a crawl in Amazon Web Services

> [!WARNING]
> **This is an unvalidated idea of how to run a crawl, meant as inspiration.** It has never been run on AWS, and it creates resources that cost money until you delete them. See the [main README](../../README.md).


## Prerequisites

- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [eksctl](https://eksctl.io/installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

Run all commands in the `deployment/aws/` folder, with:

```bash
export AWS_REGION="us-east-1"
export CRAWL_PREFIX="foo"
export S3_BUCKET="$CRAWL_PREFIX-openwpm-crawls"
```

## (One time) Provision AWS Resources

### Create the S3 bucket

```bash
aws s3 mb s3://$S3_BUCKET --region $AWS_REGION
```

### Setup EKS Cluster

```bash
./start_eks_cluster.sh $CRAWL_PREFIX-cluster $AWS_REGION $S3_BUCKET
```

### Fetch kubernetes cluster credentials for use with `kubectl`

`eksctl` already did this. On another machine:

```bash
aws eks update-kubeconfig --name $CRAWL_PREFIX-cluster --region $AWS_REGION
```

## (Optional) Configure sentry credentials

```bash
kubectl create secret generic sentry-config \
--from-literal=sentry_dsn=foo
```

## (Optional) Build and push Docker image to ECR

```bash
export REGISTRY=$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com
aws ecr create-repository --repository-name $CRAWL_PREFIX-openwpm --region $AWS_REGION
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $REGISTRY
cd path/to/OpenWPM
docker build -t $REGISTRY/$CRAWL_PREFIX-openwpm .
docker push $REGISTRY/$CRAWL_PREFIX-openwpm
cd -
```

Set `image` in `crawl.yaml` to `$REGISTRY/$CRAWL_PREFIX-openwpm`.

## Deploy the redis server which we use for the work queue

```bash
kubectl apply -f ../local/redis.yaml
kubectl wait --for=condition=Ready pod/redis-box --timeout=5m
```

## Adding sites to be crawled to the queue

```bash
echo "1,http://www.example.com
2,http://www.example.org
3,http://www.princeton.edu" > site_list.csv

../load_site_list_into_redis.sh crawl-queue site_list.csv
```

## Configure the crawl

```bash
envsubst < ./crawl.tmpl.yaml > crawl.yaml
```

Then adapt `crawl.yaml`.

### Scale up the cluster before running the crawl

```bash
eksctl scale nodegroup --cluster $CRAWL_PREFIX-cluster --region $AWS_REGION --name crawl --nodes 15
```

## Start the crawl

```bash
kubectl create -f crawl.yaml
```

## Monitor the crawl

### Queue status

```bash
kubectl exec redis-box -- redis-cli llen crawl-queue
kubectl exec redis-box -- redis-cli llen crawl-queue:processing
```

### Crawl progress and logs

```bash
watch kubectl top nodes
watch kubectl get pods --selector=job-name=openwpm-crawl
kubectl describe job openwpm-crawl
kubectl logs --selector=job-name=openwpm-crawl --prefix
```

### Inspecting crawl results

```bash
aws s3 sync s3://$S3_BUCKET/openwpm-crawl openwpm-crawl-results
```

## Deleting resources after the crawl

### Discover running instances

```bash
eksctl get cluster --region $AWS_REGION
```

### Clean up created pods

This also deletes the queue.

```bash
kubectl delete -f crawl.yaml
kubectl delete -f ../local/redis.yaml
```

### Decrease the size of the cluster while it is not in use

```bash
eksctl scale nodegroup --cluster $CRAWL_PREFIX-cluster --region $AWS_REGION --name crawl --nodes 0
```

### Deleting the EKS Cluster

```bash
eksctl delete cluster --name $CRAWL_PREFIX-cluster --region $AWS_REGION --wait
```

### Deleting the Docker image

```bash
aws ecr delete-repository --repository-name $CRAWL_PREFIX-openwpm --region $AWS_REGION --force
```

### Deleting the crawl results

```bash
aws s3 rb s3://$S3_BUCKET --force
```
