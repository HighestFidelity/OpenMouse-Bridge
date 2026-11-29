// Regression tests mined from fix commits (P9-454, reports/bug-tests-P9-454.md).
// Each test names the fix it guards and the invariant that fix restored; each
// was shown to fail with that fix reverted.
import assert from "node:assert/strict";
import test from "node:test";

import "./test-fakes/register.mjs";
import { calls, runCli } from "./test-fakes/run-cli.mjs";

const { HidDeviceAdapter } = await import("./hid-device-adapter.mjs");

// 2e6a28e: an Attack Shark X11 request that sets DPI goes to the driver (it
// used to be refused outright); only a polling-only request takes the direct
// feature-report path. Ranges over every X11 product id and DPI/polling mix.
test("2e6a28e: every X11 request with a DPI reaches the driver, polling-only takes the direct report", async () => {
  const pollingCodes = { 125: 0x08, 250: 0x04, 500: 0x02, 1000: 0x01 };
  const cases = [];
  for (const productId of [0xfa55, 0xfa60, 0xfa61]) {
    for (const dpi of [undefined, 400, 1600, 26000]) {
      for (const pollingRateHz of [undefined, 125, 1000]) {
        if (dpi === undefined && pollingRateHz === undefined) continue;
        cases.push({ productId, dpi, pollingRateHz });
      }
    }
  }
  const results = await Promise.all(cases.map(async ({ productId, dpi, pollingRateHz }) => {
    const x11 = { vendorId: 0x1d57, productId, interface: 2, path: "x11", product: "X11", usagePage: 0xff02, usage: 2 };
    const scenario = { devices: [x11], drivers: { AttackSharkHidClient: { "*": {} } } };
    const input = { brand: "Attack Shark", ...(dpi && { dpi }), ...(pollingRateHz && { pollingRateHz }) };
    return { productId, dpi, pollingRateHz, result: await runCli("apply.mjs", scenario, input) };
  }));
  for (const { productId, dpi, pollingRateHz, result } of results) {
    const label = `pid 0x${productId.toString(16)} dpi ${dpi} hz ${pollingRateHz}`;
    assert.equal(result.code, 0, `${label}: exit ${result.code}, stderr: ${result.stderr.trim()}`);
    if (dpi !== undefined) {
      assert.deepEqual(calls(result.log, "setDpi"), [["setDpi", "AttackSharkHidClient", productId, dpi]], label);
      assert.deepEqual(calls(result.log, "hid.sendFeatureReport"), [], `${label}: DPI request must not take the direct path`);
    } else {
      const code = pollingCodes[pollingRateHz];
      assert.deepEqual(calls(result.log, "hid.sendFeatureReport"), [
        ["hid.sendFeatureReport", "x11", [0x06, 0x09, 0x01, code, 0xff - code, 0, 0, 0, 0]],
      ], label);
      assert.deepEqual(calls(result.log, "open"), [], `${label}: polling-only must not open the driver`);
    }
  }
});

// 8b7c604: a feature-report reply that echoes its report id in byte 0 reaches
// the driver without that byte, at full length up to Razer's 90-byte payload;
// a reply that does not start with the id is passed through untouched.
test("8b7c604: feature replies drop exactly the echoed id byte, for every id and payload length up to 90", async () => {
  let reply = [];
  let requested;
  class Handle {
    constructor(path) { this.path = path; }
    on() {}
    removeAllListeners() {}
    getFeatureReport(_reportId, length) { requested = length; return reply; }
    close() {}
  }
  const adapter = new HidDeviceAdapter(
    [{ vendorId: 0x1532, productId: 0x00b0, interface: 0, path: "a", product: "Mouse", usagePage: 0xff00, usage: 1 }],
    null,
    Handle,
  );
  await adapter.open();
  const bytes = (view) => [...new Uint8Array(view.buffer, view.byteOffset, view.byteLength)];
  for (const reportId of [0x01, 0x05, 0x10, 0x7f, 0xff]) {
    for (const length of [1, 2, 7, 64, 89, 90]) {
      // Payload bytes never equal the id, so an echo is unambiguous.
      const payload = Array.from({ length }, (_, i) => {
        const value = (reportId + 1 + i) % 256;
        return value === reportId ? reportId ^ 0x80 : value;
      });
      reply = [reportId, ...payload];
      assert.deepEqual(bytes(await adapter.receiveFeatureReport(reportId)), payload, `id ${reportId} len ${length}: echoed id must be stripped`);
      assert.ok(requested >= 91, `id ${reportId}: asked for ${requested} bytes, a 90-byte payload plus its id needs 91`);
      reply = payload;
      assert.deepEqual(bytes(await adapter.receiveFeatureReport(reportId)), payload, `id ${reportId} len ${length}: id-less reply kept`);
    }
  }
  await adapter.close();
});
