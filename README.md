# OpenWPM Crawler

> [!WARNING]
> **These are unvalidated ideas, not supported deployments.**
> This repository shows how we think about running OpenWPM crawls on more than one machine. Take it as inspiration and expect to adapt it.
>
> - The AWS setup has never been run on AWS, and the current GCP and Kubernetes setups have not been tested on a real cluster.
> - The cloud setups create resources that cost money until you delete them. Read the scripts before you run them.
> - Test your setup with a small crawl, and check the data, before you rely on it for a study.


Launch OpenWPM crawls using Kubernetes [Job](https://kubernetes.io/docs/concepts/workloads/controllers/jobs-run-to-completion/) workloads
or stand up some docker-compose services to run the crawl in a distributed fashion.

A Redis work queue is set up and loaded with the list of URLs to crawl.

Containers running either locally
or in the cloud execute the OpenWPM crawler.py script which will continuously fetch sites to run
and exit once there are no additional sites in the queue.

## Preparations

To install all the required tools (using conda)

```bash
./install.sh
conda activate openwpm-crawler
```

## Run a crawl locally (using Kubernetes)

See [./deployment/local/README.md](./deployment/local/README.md).

## Run a crawl in Google Cloud Platform

See [./deployment/gcp/README.md](./deployment/gcp/README.md).

## Run a crawl in Amazon Web Services

See [./deployment/aws/README.md](./deployment/aws/README.md).

## Run a crawl locally (using docker-compose)

See [./deployment/local-compose/README.md](./deployment/local-compose/README.md).
This is the simplest option, requiring only docker-compose which is shipped with
Docker on both Mac and Windows, however behaviour might slightly differ from
cloud crawls.

## Analyze crawl results

```bash
jupyter notebook
```

After launching Jupyter, navigate to `analysis/Sample Analysis.ipynb` and choose `Kernel -> Change Kernel -> openwpm-crawler` in the menu.
