CREATE VIEW idesir_students
AS
SELECT 	u.id, u.user_email as email,
		wu1.meta_value as first_name,
		wu2.meta_value as last_name,
		wu3.meta_value as description,
		wu4.meta_value as wp_capabilities,
		( case	when wu4.meta_value like '%administrator%' then 'Membre association'
				when wu4.meta_value like '%editor%' then 'Membre association'
				when wu4.meta_value like '%temp-access%' then 'En attente de certification'
				when wu4.meta_value like '%no-access%' then 'Bloqué'
				when wu4.meta_value like '%all-access%' then 'Adhérent certifié'
				when wu4.meta_value like '%job-access%' then 'Recruteur externe'
				when wu4.meta_value like '%premium-access%' then 'Certifiés accès BETA'
				when wu4.meta_value like '%lim-access%' then 'Certifiés non adhérents'
				else 'AUTRE'
		  end ) as status,
		wu5.meta_value as wp_user_level,
		wu6.meta_value as full_name,
		wu7.meta_value as certification,
		wu8.meta_value as _um_last_login,
		wu9.meta_value as facebook,
		wu10.meta_value as twitter,
		wu11.meta_value as linkedin,
		wu12.meta_value as _type_profil,
        ( case	when wu12.meta_value like '%Étudiant%' then 'Étudiant'
				when wu12.meta_value like '%Diplômé%' then 'Diplômé'
				else 'AUTRE'
		  end ) as type_profil,
		wu13.meta_value as diplome,
		wu14.meta_value as _dominante,
        ( case  when wu14.meta_value like '%Ingénierie pour la Santé (IS, IB)%' then 'Ingénierie pour la Santé (IS, IB)'
                when wu14.meta_value like '%Systèmes Information (SI, LSI)%' then 'Systèmes Information (SI, LSI)'
                when wu14.meta_value like '%Imagerie Numérique (IN, INC)%' then 'Imagerie Numérique (IN, INC)'
                when wu14.meta_value like '%Autre%' then 'Autre'
                when wu14.meta_value like '%Domotique (DOMO, TICB)%' then 'Domotique (DOMO, TICB)'
                when wu14.meta_value like '%Architecture des ordinateurs (ARC, ASE)%' then 'Architecture des ordinateurs (ARC, ASE)'
                when wu14.meta_value like '%Télécommunications et Réseaux (TR, TST)%' then 'Télécommunications et Réseaux (TR, TST)'
                when wu14.meta_value like '%Matériaux (MTX)%' then 'Matériaux (MTX)'
                when wu14.meta_value like '%IoT, sécurité et ville intelligente (IoT)%' then 'IoT, sécurité et ville intelligente (IoT)'
				else 'AUTRE'
		  end ) as dominante,
		wu15.meta_value as promotion,
		( case 	when wu16.meta_value like '%Homme%' then 'Homme'
				when wu16.meta_value like '%Femme%' then 'Femme'
				else 'Non précisé'
		  end ) as genre,
		wu16.meta_value as gender,
		wu17.meta_value as entreprise,
		wu18.meta_value as country,
		wu19.meta_value as poste,
		wu20.meta_value as ville,
		wu21.meta_value as um_user_profile_url_slug_user_id,
		wu22.meta_value as profile_photo,
		( case 	when wu23.meta_value = '0' then NULL
				else FROM_UNIXTIME(wu23.meta_value)
		  end ) as last_login,
		wu23.meta_value as when_last_login,
		wu25.meta_value as github,
		wu26.meta_value as youtube,
		wu27.meta_value as tiktok,
        STR_TO_DATE(wu28.meta_value, '%Y%m%d%H%i%s') as last_update,
		wu28.meta_value as idesir_last_update,
		wu29.meta_value as twitch,
		wu30.meta_value as discord,
		wu31.meta_value as reddit,
		wu32.meta_value as has_paid_cotisation,
		wu33.meta_value as has_paid_cotisation_formid
FROM wp_users u
LEFT JOIN wp_usermeta wu1 ON u.id=wu1.user_id AND wu1.meta_key = 'first_name'
LEFT JOIN wp_usermeta wu2 ON u.id=wu2.user_id AND wu2.meta_key = 'last_name'
LEFT JOIN wp_usermeta wu3 ON u.id=wu3.user_id AND wu3.meta_key = 'description'
LEFT JOIN wp_usermeta wu4 ON u.id=wu4.user_id AND wu4.meta_key = 'wp_capabilities'
LEFT JOIN wp_usermeta wu5 ON u.id=wu5.user_id AND wu5.meta_key = 'wp_user_level'
LEFT JOIN wp_usermeta wu6 ON u.id=wu6.user_id AND wu6.meta_key = 'full_name'
LEFT JOIN wp_usermeta wu7 ON u.id=wu7.user_id AND wu7.meta_key = 'account_status'
LEFT JOIN wp_usermeta wu8 ON u.id=wu8.user_id AND wu8.meta_key = '_um_last_login'
LEFT JOIN wp_usermeta wu9 ON u.id=wu9.user_id AND wu9.meta_key = 'facebook'
LEFT JOIN wp_usermeta wu10 ON u.id=wu10.user_id AND wu10.meta_key = 'twitter'
LEFT JOIN wp_usermeta wu11 ON u.id=wu11.user_id AND wu11.meta_key = 'linkedin'
LEFT JOIN wp_usermeta wu12 ON u.id=wu12.user_id AND wu12.meta_key = 'type-profil'
LEFT JOIN wp_usermeta wu13 ON u.id=wu13.user_id AND wu13.meta_key = 'diplome'
LEFT JOIN wp_usermeta wu14 ON u.id=wu14.user_id AND wu14.meta_key = 'dominante'
LEFT JOIN wp_usermeta wu15 ON u.id=wu15.user_id AND wu15.meta_key = 'promotion'
LEFT JOIN wp_usermeta wu16 ON u.id=wu16.user_id AND wu16.meta_key = 'gender'
LEFT JOIN wp_usermeta wu17 ON u.id=wu17.user_id AND wu17.meta_key = 'entreprise'
LEFT JOIN wp_usermeta wu18 ON u.id=wu18.user_id AND wu18.meta_key = 'country'
LEFT JOIN wp_usermeta wu19 ON u.id=wu19.user_id AND wu19.meta_key = 'poste'
LEFT JOIN wp_usermeta wu20 ON u.id=wu20.user_id AND wu20.meta_key = 'ville'
LEFT JOIN wp_usermeta wu21 ON u.id=wu21.user_id AND wu21.meta_key = 'um_user_profile_url_slug_user_id'
LEFT JOIN wp_usermeta wu22 ON u.id=wu22.user_id AND wu22.meta_key = 'profile_photo'
LEFT JOIN wp_usermeta wu23 ON u.id=wu23.user_id AND wu23.meta_key = 'when_last_login'
LEFT JOIN wp_usermeta wu25 ON u.id=wu25.user_id AND wu25.meta_key = 'github'
LEFT JOIN wp_usermeta wu26 ON u.id=wu26.user_id AND wu26.meta_key = 'youtube'
LEFT JOIN wp_usermeta wu27 ON u.id=wu27.user_id AND wu27.meta_key = 'tiktok'
LEFT JOIN wp_usermeta wu28 ON u.id=wu28.user_id AND wu28.meta_key = 'idesir_last_update'
LEFT JOIN wp_usermeta wu29 ON u.id=wu29.user_id AND wu29.meta_key = 'twitch'
LEFT JOIN wp_usermeta wu30 ON u.id=wu30.user_id AND wu30.meta_key = 'discord'
LEFT JOIN wp_usermeta wu31 ON u.id=wu31.user_id AND wu31.meta_key = 'reddit'
LEFT JOIN wp_usermeta wu32 ON u.id=wu32.user_id AND wu32.meta_key = 'has_paid_cotisation'
LEFT JOIN wp_usermeta wu33 ON u.id=wu33.user_id AND wu33.meta_key = 'has_paid_cotisation_formid'