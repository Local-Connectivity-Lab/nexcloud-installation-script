# I ran this successfully on debian

set -e
set -u
set -o pipefail
set -x

if [ -z "${DB_PASS:-}" ]; then
  echo "Error: Environment variable DB_PASS is not set"
  exit 1
fi

# Set private IP to tell apache where it is listening or else a reverse proxy wont work
if [ -z "${PRIVATE_IP:-}" ]; then
  echo "Error: Environment variable PRIVATE_IP is not set"
  exit 1
fi


apt update 
apt upgrade

apt install wget unzip imagemagick ffmpeg php8.3 php8.3-{fpm,cli,curl,gd,mbstring,xml,zip,bz2,intl,bcmath,gmp,imagick,mysql} -y

# Install this for ldap support, if not desired, feel free to comment this out
apt install php8.3-ldap
        

apt-get install apache2 apache2-utils -y

cd /etc/apache2/sites-available

cat << EOF > nextcloud.conf
<VirtualHost *:80>
  DocumentRoot /var/www/nextcloud/
  ServerName  $PRIVATE_IP

  <Directory /var/www/nextcloud/>
    Require all granted
    AllowOverride All
    Options FollowSymLinks MultiViews

    <IfModule mod_dav.c>
      Dav off
    </IfModule>
  </Directory>
</VirtualHost>

<FilesMatch \.php$>
    SetHandler "proxy:unix:/run/php/php8.3-fpm.sock|fcgi://localhost"
</FilesMatch>
EOF

a2ensite nextcloud.conf
a2dissite 000-default.conf
a2enmod proxy_fcgi setenvif
a2enmod rewrite headers env dir mime


apt install redis-server php-redis -y
phpenmod redis
systemctl restart apache2
systemctl restart php8.3-fpm


apt install mariadb-server mariadb-client -y

mysql -e "CREATE DATABASE nextcloud;"
mysql -e "CREATE USER 'nextcloud'@'localhost' IDENTIFIED BY '$DB_PASS';"
mysql -e "GRANT ALL PRIVILEGES ON nextcloud.* TO 'nextcloud'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"


cd /var/www/
wget https://download.nextcloud.com/server/releases/latest.zip
unzip latest.zip
chown -R www-data:www-data /var/www/nextcloud
chmod -R 755 /var/www/nextcloud
