#!/bin/bash
set -e

if [[ $# -lt 3 ]]; then
    echo "Usage: start_eks_cluster.sh cluster_name region s3_bucket" >&2
    exit 1
fi
CLUSTER_NAME=$1
REGION=$2
S3_BUCKET=$3

eksctl create cluster -f - <<EOF
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig
metadata:
  name: $CLUSTER_NAME
  region: $REGION
  tags:
    app: openwpm
autoModeConfig:
  enabled: false
vpc:
  nat:
    gateway: Disable # the nodes have public IP addresses
managedNodeGroups:
  - name: crawl
    instanceType: c7i.4xlarge
    desiredCapacity: 1
    minSize: 0
    maxSize: 30
addons:
  - name: eks-pod-identity-agent
iam:
  podIdentityAssociations:
    # Pods with this service account can write to the bucket without access keys
    - namespace: default
      serviceAccountName: openwpm-crawl
      createServiceAccount: true
      permissionPolicy:
        Version: "2012-10-17"
        Statement:
          - Effect: Allow
            Action: s3:ListBucket
            Resource: arn:aws:s3:::$S3_BUCKET
          - Effect: Allow
            Action:
              - s3:GetObject
              - s3:PutObject
              - s3:AbortMultipartUpload
            Resource: arn:aws:s3:::$S3_BUCKET/*
EOF
