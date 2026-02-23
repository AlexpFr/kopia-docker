#!/bin/bash
DOCKER="docker exec Kopia"
SERVER_USERNAME="kopia"
SERVER_HOSTNAME="kopia"
REPOSITORY_PATH="/app/repository"
ADMIN_ACL_USER="user@kopia"
ADMIN_ACL_PASSWORD=$(openssl rand -base64 64)

# Repository accessible UNIQUEMENT par backup user
sudo mkdir -p /var/backups/kopia-repo
sudo chown backup:backup /var/backups/kopia-repo
sudo chmod 700 /var/backups/kopia-repo

# Donner au backup user accès en lecture aux répertoires importants
sudo setfacl -R -m u:backup:rx /home
sudo setfacl -R -m u:backup:rx /etc
sudo setfacl -R -m u:backup:rx /var

printf "Kopia user 'user@kopia' password: %s\n" "$PASSWORD"

$DOCKER kopia repository create filesystem --path="$REPOSITORY_PATH" --override-username=$SERVER_USERNAME --override-hostname=$SERVER_HOSTNAME
$DOCKER kopia server acl enable
$DOCKER kopia server users add $ADMIN_ACL_USER --user-password="$ADMIN_ACL_PASSWORD"
$DOCKER kopia server acl add --user $ADMIN_ACL_USER --access FULL --target type=snapshot
$DOCKER kopia server acl add --user $ADMIN_ACL_USER --access FULL --target type:policy,policyType:global
$DOCKER kopia server acl add --user $ADMIN_ACL_USER --access FULL --target type=user
$DOCKER kopia server acl add --user $ADMIN_ACL_USER --access FULL --target type=acl

$DOCKER kopia server refresh
