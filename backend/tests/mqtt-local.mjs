import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { setTimeout as delay } from 'node:timers/promises';

const runtime = new URL('../../../taskflow-backend/.local/', import.meta.url);
const loadMqtt = createRequire(new URL('mqtt-test/package.json', runtime));
const { connectAsync } = loadMqtt('mqtt');
const config = new URL('mqtt/credenciales-demo.json', runtime);
const demoAccounts = JSON.parse(await readFile(config, 'utf8'));
const env = await readFile(new URL('../.env', import.meta.url), 'utf8');
const demoPassword = env.match(/^TASKFLOW_DEMO_PASSWORD=(.+)$/m)[1].trim().replace(/^["']|["']$/g, '');
const broker = 'ws://127.0.0.1:9001/mqtt';
const apiBase = 'http://127.0.0.1:8010/api';
const clients = [];

async function call(method, path, { token, company, body, status = 200 } = {}) {
    const response = await fetch(apiBase + path, {
        method,
        headers: {
            Accept: 'application/json',
            ...(token ? { Authorization: 'Bearer ' + token } : {}),
            ...(company ? { 'X-Empresa-Id': company } : {}),
            ...(body ? { 'Content-Type': 'application/json' } : {}),
        },
        body: body ? JSON.stringify(body) : undefined,
        signal: AbortSignal.timeout(15000),
    });
    const result = await response.json();
    assert.equal(response.status, status, method + ' ' + path + ' ' + (result.message ?? ''));
    return result.data ?? result;
}

async function subscriber(email) {
    const account = demoAccounts.find((candidate) => candidate.email === email);
    assert.ok(account, 'Falta la cuenta MQTT de prueba ' + email);
    const client = await connectAsync(broker, {
        username: account.username,
        password: account.password,
        protocolVersion: 5,
        reconnectPeriod: 0,
        connectTimeout: 7000,
    });
    clients.push(client);
    const messages = [];
    client.on('message', (topic, body, packet) => {
        messages.push({ topic, body: JSON.parse(body.toString()), qos: packet.qos, retain: packet.retain });
    });
    const grants = await client.subscribeAsync(account.topic, { qos: 1 });
    assert.equal(grants[0].qos, 1);
    return { client, messages, topic: account.topic };
}

async function waitForEvent(subscriber, taskId, type) {
    const deadline = Date.now() + 35000;
    do {
        const item = subscriber.messages.find(({ body }) => body.tarea_id === taskId && body.evento === type);
        if (item) {
            assert.equal(item.topic, subscriber.topic);
            assert.equal(item.qos, 1);
            assert.equal(item.retain, false);
            assert.ok(item.body.id);
            assert.ok(Number.isFinite(Date.parse(item.body.ocurrido_en)));
            return item.body;
        }
        await delay(200);
    } while (Date.now() < deadline);
    assert.fail('No llegó ' + type + ' para la tarea ' + taskId);
}

let session;
let task;
let identity;
try {
    await assert.rejects(connectAsync(broker, {
        protocolVersion: 5, reconnectPeriod: 0, connectTimeout: 7000,
    }), /not authorized|bad user name|not authorised/i);
    const administrator = await subscriber('admin.andina@taskflow.test');
    const collaborator = await subscriber('colab.andina@taskflow.test');
    const costa = await subscriber('admin.costa@taskflow.test');
    try {
        await costa.client.subscribeAsync(administrator.topic, { qos: 1 });
    } catch (error) {
        assert.match(error.message, /not authorized|failure|granted|128|135/i);
    }

    session = await call('POST', '/login', {
        body: { email: 'admin.andina@taskflow.test', password: demoPassword },
    });
    identity = { token: session.token, company: session.usuario.empresas[0].id };
    const board = (await call('GET', '/tableros', identity)).data[0];
    const colleague = (await call('GET', '/usuarios', identity)).data.find(
        (user) => user.email === 'colab.andina@taskflow.test',
    );
    task = await call('POST', '/tareas', {
        ...identity, status: 201,
        body: { tablero_id: board.id, titulo: 'Prueba local MQTT - ' + new Date().toISOString() },
    });
    const created = await waitForEvent(administrator, task.id, 'task.created');
    assert.equal(created.empresa_id, identity.company);
    assert.equal(collaborator.messages.some(({ body }) => body.tarea_id === task.id), false);

    await call('POST', '/tareas/' + task.id + '/asignaciones', {
        ...identity, body: { usuario_id: colleague.id },
    });
    const [assignedAdmin, assignedCollaborator] = await Promise.all([
        waitForEvent(administrator, task.id, 'task.assigned'),
        waitForEvent(collaborator, task.id, 'task.assigned'),
    ]);
    assert.equal(assignedAdmin.id, assignedCollaborator.id);
    assert.equal(costa.messages.some(({ body }) => body.tarea_id === task.id), false);
    console.log(JSON.stringify({ tarea: task.id, creado: created.id, asignado: assignedAdmin.id, qos: 1 }));
    console.log('WebSocket autenticado, aviso automático de Laravel y aislamiento entre empresas verificados.');
} finally {
    try {
        if (task && identity) await call('DELETE', '/tareas/' + task.id, identity);
        if (session && identity) await call('POST', '/logout', identity);
    } finally {
        await Promise.all(clients.map((client) => client.endAsync()));
    }
}
