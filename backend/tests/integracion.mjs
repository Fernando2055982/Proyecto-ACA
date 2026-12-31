import assert from 'node:assert/strict';

const base = 'http://127.0.0.1:8011/api';
const password = process.env.TASKFLOW_DEMO_PASSWORD;
assert.ok(password, 'Ejecuta el archivo con node --env-file=.env.');
assert.equal(process.env.TASKFLOW_PRUEBAS, '1', 'Este flujo modifica datos. Usa la instancia aislada de pruebas.');

async function call(method, path, { token, company, body, status = 200, cacheControl } = {}) {
    const response = await fetch(base + path, {
        method,
        headers: {
            Accept: 'application/json',
            ...(token ? { Authorization: 'Bearer ' + token } : {}),
            ...(company ? { 'X-Empresa-Id': company } : {}),
            ...(body === undefined ? {} : { 'Content-Type': 'application/json' }),
        },
        body: body === undefined ? undefined : JSON.stringify(body),
        signal: AbortSignal.timeout(15000),
    });
    const result = await response.json();
    assert.equal(response.status, status, method + ' ' + path + ' ' + (result.message ?? ''));
    if (cacheControl) {
        assert.ok(response.headers.get('cache-control')?.includes(cacheControl));
    }
    return result.data ?? result;
}

async function login(email) {
    return call('POST', '/login', { body: { email, password }, cacheControl: 'no-store' });
}

const suffix = Date.now().toString(36);
const health = await call('GET', '/salud');
assert.equal(health.servicio, 'taskflow');
assert.equal(health.pruebas, true, 'El servidor debe usar el entorno testing y la base sistema_tareas_pruebas.');
await call('GET', '/tareas', { status: 401 });
for (const email of ['admin.andina@taskflow.test', 'inexistente@taskflow.test']) {
    const result = await call('POST', '/login', { body: { email, password: 'Clave de prueba incorrecta' }, status: 422 });
    assert.deepEqual(result.errors.email, ['Credenciales inválidas o cuenta desactivada.']);
}
const superadmin = await login('superadmin@taskflow.test');
const andina = await login('admin.andina@taskflow.test');
const costa = await login('admin.costa@taskflow.test');
const tenant = { token: andina.token, company: andina.usuario.empresas[0].id };
const other = { token: costa.token, company: costa.usuario.empresas[0].id };

const newCompany = await call('POST', '/empresas', {
    token: superadmin.token, body: { nombre: 'Empresa de pruebas ' + suffix }, status: 201,
});
assert.ok(newCompany.id);
await call('POST', '/empresas', { ...tenant, body: { nombre: 'Otra' }, status: 403 });
await call('GET', '/tareas', { token: andina.token, company: other.company, status: 403 });
await call('POST', '/usuarios', {
    token: superadmin.token, company: newCompany.id, status: 201,
    body: { nombre: 'Administrador de prueba', email: 'admin.' + suffix + '@taskflow.test', password, rol: 'ADMIN_EMPRESA' },
});
const userEmail = 'colab.' + suffix + '@taskflow.test';
await call('POST', '/usuarios', {
    ...tenant, status: 422, body: { nombre: 'Longitud en bytes', email: userEmail, password: 'á'.repeat(37) },
});
const employee = await call('POST', '/usuarios', {
    ...tenant, status: 201, body: { nombre: 'Colaborador de prueba', email: userEmail, password },
});
const collaborator = { token: (await login(userEmail)).token, company: tenant.company };
const board = (await call('GET', '/tableros', tenant)).data[0];
const foreignBoard = (await call('GET', '/tableros', other)).data[0];
const state = (type) => board.estados.find((item) => item.tipo === type).id;
await call('POST', '/tareas', { ...tenant, status: 404, body: { tablero_id: foreignBoard.id, titulo: 'Aislamiento' } });
await call('POST', '/tareas', { ...collaborator, status: 403, body: { tablero_id: board.id, titulo: 'Rol limitado' } });

const task = await call('POST', '/tareas', {
    ...tenant, status: 201, body: {
        tablero_id: board.id, titulo: 'Flujo de prueba ' + suffix, prioridad: 'URGENT',
        fecha_inicio: '2027-01-02T10:00:00-05:00', fecha_limite: '2027-01-05T10:00:00-05:00',
    },
});
assert.equal(task.estado_id, state('TODO'));
assert.equal(task.prioridad, 'URGENT');
assert.ok(task.fecha_limite.startsWith('2027-01-05 15:00:00'));
const taskPath = '/tareas/' + task.id;
await call('GET', taskPath, { ...other, status: 404 });
await call('GET', taskPath + '/historial', { ...other, status: 404 });
await call('GET', taskPath, { ...collaborator, status: 404 });
await call('PATCH', taskPath, { ...tenant, body: { tablero_id: null }, status: 422 });
await call('PATCH', taskPath, { ...tenant, body: { tablero_id: foreignBoard.id }, status: 422 });
assert.equal((await call('GET', taskPath, tenant)).tablero_id, board.id);
await call('POST', taskPath + '/asignaciones', { ...tenant, body: { usuario_id: costa.usuario.id }, status: 422 });
await call('POST', taskPath + '/asignaciones', { ...tenant, body: { usuario_id: employee.id } });
await call('POST', taskPath + '/asignaciones', { ...tenant, body: { usuario_id: employee.id } });
await call('PATCH', taskPath, { ...tenant, body: { fecha_limite: '2027-01-01T10:00:00Z' }, status: 422 });
await call('PATCH', taskPath + '/estado', { ...collaborator, body: { estado_id: foreignBoard.estados[0].id }, status: 422 });
await call('PATCH', taskPath + '/estado', { ...collaborator, body: { estado_id: state('DONE') }, status: 403 });
await call('PATCH', taskPath + '/estado', { ...collaborator, body: { estado_id: state('CUSTOM') }, status: 409 });
await call('PATCH', taskPath + '/estado', { ...collaborator, body: { estado_id: state('DOING') } });
const text = "Revisé d'Artagnan en el entorno de pruebas.";
const comment = await call('POST', taskPath + '/comentarios', { ...collaborator, status: 201, body: { texto: text } });
assert.equal(comment.texto, text);
await call('PATCH', taskPath + '/estado', { ...collaborator, body: { estado_id: state('CUSTOM') } });
await call('PATCH', taskPath + '/estado', { ...tenant, body: { estado_id: state('DONE') } });
await call('DELETE', taskPath, tenant);
assert.equal((await call('GET', taskPath, tenant)).estado_id, state('ARCHIVED'));
const events = (await call('GET', taskPath + '/historial', tenant)).data;
assert.equal(events.filter((event) => event.evento === 'task.assigned').length, 1);
assert.ok(events.some((event) => event.evento === 'task.completed'));
assert.ok(events.some((event) => event.evento === 'task.commented'));
assert.ok((await call('GET', '/notificaciones', collaborator)).data.some((item) => item.tarea_id === task.id));
assert.ok((await call('GET', '/reportes', tenant)).por_estado.ARCHIVED >= 1);
await call('PATCH', '/usuarios/' + employee.id, { ...tenant, body: { activo: false } });
await call('GET', taskPath, { ...collaborator, status: 403 });
await call('POST', '/logout', { token: andina.token });
await call('GET', '/me', { token: andina.token, status: 401 });

console.log('Integración verificada: sesión, empresas, usuarios, permisos, Kanban, asignación, comentarios, historial, reportes y notificaciones.');
