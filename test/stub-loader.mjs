let map = {};

export async function initialize(data) {
  map = data ?? {};
}

export async function resolve(specifier, context, nextResolve) {
  if (map[specifier]) {
    return { url: map[specifier], shortCircuit: true };
  }
  return nextResolve(specifier, context);
}
