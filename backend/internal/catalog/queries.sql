-- name: ListCategories :many
SELECT c.id, c.slug, c.title, c.description,
       count(q.id) FILTER (WHERE q.type = 'open')::integer AS open_count,
       count(q.id) FILTER (WHERE q.type = 'multiple')::integer AS multiple_count,
       c.premium, c.preview_count
FROM categories c
LEFT JOIN questions q ON q.category_id = c.id AND q.active
WHERE c.active
GROUP BY c.id
ORDER BY c.position;

-- name: GetCategory :one
SELECT id, slug, title, description, premium, preview_count
FROM categories WHERE slug = $1 AND active;

-- name: ListQuestions :many
SELECT q.id, q.slug, q.prompt, q.type, q.prediction_prompt
FROM questions q
JOIN categories c ON c.id = q.category_id
WHERE c.slug = $1 AND c.active AND q.active
ORDER BY q.slug;

-- name: ListQuestionOptions :many
SELECT o.question_id, o.id, o.label
FROM question_options o
JOIN questions q ON q.id = o.question_id
JOIN categories c ON c.id = q.category_id
WHERE c.slug = $1 AND c.active AND q.active
ORDER BY o.question_id, o.position;
