CREATE VIEW idesir_donations
AS
SELECT 	donation.donation_id,
		wgdnrs.user_id as user_id,
		wgd1.meta_value as form_title,
		wgd2.meta_value as form_id,
		CAST(REPLACE(wgd3.meta_value, '.', ',') AS DECIMAL(10,2)) AS don_value,
		STR_TO_DATE(wgd4.meta_value, '%Y-%m-%d %H:%i:%s') as donation_date,
		wgd5.meta_value as donation_comment,
		wgd6.meta_value as donation_donor_id,
		wgd7.meta_value as transaction_id
FROM (SELECT DISTINCT donation_id FROM wp_give_donationmeta wgd) donation
LEFT JOIN wp_give_donationmeta wgd1 ON donation.donation_id=wgd1.donation_id AND wgd1.meta_key = '_give_payment_form_title'
LEFT JOIN wp_give_donationmeta wgd2 ON donation.donation_id=wgd2.donation_id AND wgd2.meta_key = '_give_payment_form_id'
LEFT JOIN wp_give_donationmeta wgd3 ON donation.donation_id=wgd3.donation_id AND wgd3.meta_key = '_give_payment_total'
LEFT JOIN wp_give_donationmeta wgd4 ON donation.donation_id=wgd4.donation_id AND wgd4.meta_key = '_give_completed_date'
LEFT JOIN wp_give_donationmeta wgd5 ON donation.donation_id=wgd5.donation_id AND wgd5.meta_key = '_give_donation_comment'
LEFT JOIN wp_give_donationmeta wgd6 ON donation.donation_id=wgd6.donation_id AND wgd6.meta_key = '_give_payment_donor_id'
LEFT JOIN wp_give_donationmeta wgd7 ON donation.donation_id=wgd7.donation_id AND wgd7.meta_key = '_give_payment_transaction_id'
LEFT JOIN wp_give_donors wgdnrs ON wgdnrs.payment_ids LIKE CONCAT('%',donation.donation_id,'%')
WHERE wgd7.meta_value IS NOT NULL