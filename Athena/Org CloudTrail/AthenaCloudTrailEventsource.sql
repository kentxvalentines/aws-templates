select * from cloudtrail_logs
where
    account = '976264164493' AND
    LOWER(eventname) LIKE '%support%'
limit 10