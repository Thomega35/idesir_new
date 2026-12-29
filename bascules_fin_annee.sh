# A utiliser avec WP-CLI :
curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
chmod +x wp-cli.phar
mv wp-cli.phar /usr/local/bin/wp
wp --info

## Script complet :
CSV_FILE=/tmp/students.csv
MAX_PROMO=2023

## Version simple :
wp user list  --allow-root --meta_key=type-profil --meta_value='a:1:{i:0;s:12:"Étudiant·e";}' --format=csv > $CSV_FILE
while IFS=, read -r ID USER_LOGIN DISPLAY_NAME USER_EMAIL USER_REGISTERED ROLES; do
    PROMO=$(wp user meta get $ID promotion --allow-root)
    if [ $PROMO -lt $MAX_PROMO ]
    then
        echo "$USER_EMAIL : La promo colle ($PROMO) et il est toujours noté comme étudiant : On le change !";
        ## Passage en diplômé
    else
        echo "$USER_EMAIL : La promo ne colle pas ($PROMO), il est encore étudiant. On ne fait rien.";
    fi
done < $CSV_FILE

## Version compliquée :
wp user list  --allow-root --meta_key=type-profil --meta_value='a:1:{i:0;s:12:"Étudiant·e";}' --format=csv > $CSV_FILE
while IFS=, read -r ID USER_LOGIN DISPLAY_NAME USER_EMAIL USER_REGISTERED ROLES; do
    PROMO=$(wp user meta get $ID promotion --allow-root)
    if [ $PROMO -lt $MAX_PROMO ]
    then
        if [[ $(wp user meta get $ID has_paid_cotisation --allow-root) ]]
        then
            echo "$USER_EMAIL : La promo colle ($PROMO), mais il a déjà cotisé. C'est OK. On ne fait rien.";
        else
            echo "$USER_EMAIL : La promo colle ($PROMO) et il n'a pas cotisé. On le change !";
        fi
    else
        echo "$USER_EMAIL : La promo ne colle ($PROMO) pas, il est encore étudiant. On ne fait rien.";
    fi
done < $CSV_FILE
