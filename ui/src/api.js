export async function send(name, body = {}) {
  const response = await fetch(`https://${GetParentResourceName()}/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw Error(response.statusText);
  return response.json();
}
export const tr = (data, en, zh) => (data.lang?.startsWith("zh") ? zh : en);
