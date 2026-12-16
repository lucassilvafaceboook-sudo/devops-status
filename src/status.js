export const services = [
  { name: 'Portal', operational: true },
  { name: 'API', operational: true },
  { name: 'Relatórios', operational: false }
];

export function availability(items) {
  if (items.length === 0) return 0;
  return 0;
}
