UPDATE matches
SET similarity_score = 0.87,
    match_reasons = '[
        {"criterion":"category","matched":true,"detail":"Ista kategorija"},
        {"criterion":"color","matched":null,"detail":"Boja nije navedena"},
        {"criterion":"date","matched":true,"detail":"Prijavljeno istog dana"},
        {"criterion":"location","matched":true,"detail":"Oko 370 m udaljenosti"},
        {"criterion":"description","matched":true,"detail":"Poklapaju se riječi: kožni novčanik"},
        {"criterion":"community","matched":false,"detail":"Nije povezana sa zajednicom"},
        {"criterion":"event","matched":false,"detail":"Nije povezana sa događajem"}
    ]'::jsonb
WHERE match_id = '00000000-0000-4000-8000-000000000511';

UPDATE matches
SET similarity_score = 0.64,
    match_reasons = '[
        {"criterion":"category","matched":true,"detail":"Ista kategorija"},
        {"criterion":"color","matched":null,"detail":"Boja nije navedena"},
        {"criterion":"date","matched":true,"detail":"Isti dan, oko 18 minuta razlike"},
        {"criterion":"location","matched":true,"detail":"Oko 370 m udaljenosti"},
        {"criterion":"description","matched":true,"detail":"Poklapaju se riječi: kožni novčanik"},
        {"criterion":"community","matched":false,"detail":"Nije ista zajednica"},
        {"criterion":"event","matched":false,"detail":"Nije isti događaj"}
    ]'::jsonb
WHERE match_id = '00000000-0000-4000-8000-000000000512';
