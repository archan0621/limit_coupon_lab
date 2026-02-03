#!/bin/bash

echo "Waiting for CockroachDB cluster to be ready..."
sleep 10

echo "Initializing CockroachDB cluster..."
cockroach init --insecure --host=cockroachdb-1 || echo "Cluster already initialized, skipping..."

echo "Waiting for cluster initialization..."
sleep 5

echo "Creating database..."
cockroach sql --insecure --host=cockroachdb-1 --execute="CREATE DATABASE IF NOT EXISTS limit_coupon;"

echo "Database 'limit_coupon' created successfully!"
