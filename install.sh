
set -e
set -u
set -o pipefail
set -x

if [ -z "${DB_PASS:-}" ]; then
  echo "Error: Environment variable DB_PASS is not set"
  exit 1
fi


apt update 
apt upgrade



apt-get install apt-transport-https lsb-release ca-certificates wget -y
wget -O /etc/apt/trusted.gpg.d/php.gpg https://packages.sury.org/php/apt.gpg 
sh -c 'echo "deb https://packages.sury.org/php/ $(lsb_release -sc) main" > /etc/apt/sources.list.d/php.list'
apt-get update
apt-get install unzip imagemagick php8.3 php8.3-{fpm,cli,curl,gd,mbstring,xml,zip,bz2,intl,bcmath,gmp,imagick,mysql} -y
        



apt-get install apache2 apache2-utils -y


cd /etc/apache2/sites-available

cat << EOF > nextcloud.conf
Alias /nextcloud "/var/www/nextcloud/"

<Directory /var/www/nextcloud/>
  Require all granted
  AllowOverride All
  Options FollowSymLinks MultiViews

  <IfModule mod_dav.c>
    Dav off
  </IfModule>
</Directory>

ProxyFCGIBackendType FPM

<FilesMatch remote.php>
  SetEnvIf Authorization "(.*)" HTTP_AUTHORIZATION=\$1
</FilesMatch>

<FilesMatch \.php$>
    SetHandler "proxy:unix:/run/php/php8.3-fpm.sock|fcgi://localhost"
</FilesMatch>
EOF

a2ensite nextcloud.conf
a2dissite 000-default.conf
a2enmod proxy_fcgi setenvif
a2enmod rewrite headers env dir mime





apt-get install mariadb-server mariadb-client -y

apt-get install redis-server php-redis -y
phpenmod redis
systemctl restart apache2
systemctl restart php8.3-fpm


mysql -e "CREATE DATABASE nextcloud;"
mysql -e "CREATE USER 'nextcloud'@'localhost' IDENTIFIED BY '$DB_PASS';"
mysql -e "GRANT ALL PRIVILEGES ON nextcloud.* TO 'nextcloud'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"


cd /var/www/
wget https://download.nextcloud.com/server/releases/latest.zip
unzip latest.zip
chown -R www-data:www-data /var/www/nextcloud
chmod -R 755 /var/www/nextcloud


apt-get install ffmpeg -y

echo "Nextcloud installation has been completed successfully!"
