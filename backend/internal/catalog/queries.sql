-- name: ListCategories :many
SELECT c.id, c.slug, c.title, c.description,
       count(q.id) FILTER (WHERE q.type = 'open')::integer AS open_count,
       count(q.id) FILTER (WHERE q.type = 'multiple')::integer AS multiple_count
FROM categories c
LEFT JOIN questions q ON q.category_id = c.id AND q.active
WHERE c.active
GROUP BY c.id
ORDER BY c.position;
