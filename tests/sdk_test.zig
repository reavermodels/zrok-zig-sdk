//! Integration suite of the SDK against an in-process mock of the zrok
//! controller, mirroring the suites of the other zrok SDKs.

const std = @import("std");
const zrok = @import("zrok");
const mock = @import("mock.zig");
const Io = std.Io;

/// Creates a client pointed at a freshly started mock server.
fn testClient(allocator: std.mem.Allocator, io: Io, response: []const u8) !struct {
    client: zrok.ZrokClient,
    server: *mock.MockServer,
} {
    const server = try mock.MockServer.start(allocator, io, response);
    const endpoint = try std.fmt.allocPrint(allocator, "http://127.0.0.1:{d}", .{server.port});
    defer allocator.free(endpoint);
    var client = try zrok.ZrokClient.init(allocator, io, endpoint);
    try client.setToken("token-123");
    return .{ .client = client, .server = server };
}

test "sends auth and accept headers and decodes a typed response" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK",
        \\{"version":"v2.0.11 [d8e5316d]","touLink":"https://netfoundry.io/legal-items/","invitesOpen":true,"inviteTokenContact":"invite@zrok.io"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var configuration = try t.client.metadata().configuration(allocator);
    defer configuration.deinit();
    try std.testing.expectEqualStrings("v2.0.11 [d8e5316d]", configuration.value.version);
    try std.testing.expectEqualStrings("https://netfoundry.io/legal-items/", configuration.value.touLink);
    try std.testing.expect(configuration.value.invitesOpen);
    // Fields omitted by the controller fall back to their defaults.
    try std.testing.expect(!configuration.value.requiresInviteToken);
    try std.testing.expectEqualStrings("", configuration.value.newAccountLink);

    const recorded = t.server.recorded();
    try std.testing.expectEqual(@as(usize, 1), recorded.len);
    try mock.expectRequestContains(recorded, 0, "GET /api/v2/configuration HTTP/1.1");
    try mock.expectRequestContains(recorded, 0, "x-token: token-123");
    try mock.expectRequestContains(recorded, 0, "accept: application/json, application/zrok.v1+json");
}

test "sends bodies with the zrok media type" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "\"jwt-token\"");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var token = try t.client.account().login(allocator, .{
        .email = "a@b.c",
        .password = "secret",
    });
    defer token.deinit();
    try std.testing.expectEqualStrings("jwt-token", token.value);

    const recorded = t.server.recorded();
    try std.testing.expectEqual(@as(usize, 1), recorded.len);
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/login HTTP/1.1");
    try mock.expectRequestContains(recorded, 0, "content-type: application/zrok.v1+json");
    try mock.expectRequestContains(recorded, 0, "{\"email\":\"a@b.c\",\"password\":\"secret\"}");
}

test "serializes query parameters and skips null filters" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "{\"shares\":[]}");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var list = try t.client.metadata().listShares(allocator, .{
        .envZId = "zid-1",
        .shareMode = "public",
        .activityDuration = "24h",
    });
    defer list.deinit();
    try std.testing.expectEqual(@as(usize, 0), list.value.shares.len);

    const recorded = t.server.recorded();
    try std.testing.expectEqual(@as(usize, 1), recorded.len);
    try mock.expectRequestContains(recorded, 0, "GET /api/v2/shares?envZId=zid-1&shareMode=public&activityDuration=24h HTTP/1.1");
}

test "maps controller errors with status, code and message" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "401 Unauthorized",
        \\{"code":401,"message":"unauthenticated for invalid credentials"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try std.testing.expectError(error.Api, t.client.metadata().overview(allocator));
    const detail = t.client.lastApiError();
    try std.testing.expectEqual(@as(u16, 401), detail.status);
    try std.testing.expectEqual(@as(?i64, 401), detail.code);
    try std.testing.expectEqualStrings("unauthenticated for invalid credentials", detail.message);
}

test "handles empty responses" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try std.testing.expectError(error.EmptyResponse, t.client.metadata().overview(allocator));
}

test "error bodies of every shape are understood" {
    // {code,message}
    {
        var client = try zrok.ZrokClient.init(std.testing.allocator, std.testing.io, "https://api-v2.zrok.io");
        defer client.deinit();
        client.recordApiErrorForTests("{\"code\":400,\"message\":\"bad request\"}", 400);
        try std.testing.expectEqual(@as(?i64, 400), client.lastApiError().code);
        try std.testing.expectEqualStrings("bad request", client.lastApiError().message);
    }
    // {error}
    {
        var client = try zrok.ZrokClient.init(std.testing.allocator, std.testing.io, "https://api-v2.zrok.io");
        defer client.deinit();
        client.recordApiErrorForTests("{\"error\":\"alternative\"}", 400);
        try std.testing.expectEqualStrings("alternative", client.lastApiError().message);
    }
    // quoted plain string
    {
        var client = try zrok.ZrokClient.init(std.testing.allocator, std.testing.io, "https://api-v2.zrok.io");
        defer client.deinit();
        client.recordApiErrorForTests("\"plain string\"", 400);
        try std.testing.expectEqualStrings("plain string", client.lastApiError().message);
    }
    // empty body
    {
        var client = try zrok.ZrokClient.init(std.testing.allocator, std.testing.io, "https://api-v2.zrok.io");
        defer client.deinit();
        client.recordApiErrorForTests("", 400);
        try std.testing.expectEqualStrings(
            "no error details returned by the controller",
            client.lastApiError().message,
        );
    }
    // raw non-JSON body
    {
        var client = try zrok.ZrokClient.init(std.testing.allocator, std.testing.io, "https://api-v2.zrok.io");
        defer client.deinit();
        client.recordApiErrorForTests("<html>proxied</html>", 502);
        try std.testing.expectEqualStrings("<html>proxied</html>", client.lastApiError().message);
        try std.testing.expectEqual(@as(u16, 502), client.lastApiError().status);
    }
}

test "share sends the request and decodes the response" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created",
        \\{"frontendProxyEndpoints":["https://share.example.com"],"shareToken":"shr-1234"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var share = try t.client.share().share(allocator, zrok.ShareRequest.init(
        "zid-1234",
        .public,
        .proxy,
        "http://localhost:8080",
    ));
    defer share.deinit();
    try std.testing.expectEqualStrings("shr-1234", share.value.shareToken);
    try std.testing.expectEqual(@as(usize, 1), share.value.frontendProxyEndpoints.len);
    try std.testing.expectEqualStrings("https://share.example.com", share.value.frontendProxyEndpoints[0]);

    const recorded = t.server.recorded();
    try std.testing.expectEqual(@as(usize, 1), recorded.len);
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/share HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"envZId\":\"zid-1234\",\"shareMode\":\"public\",\"backendMode\":\"proxy\",\"target\":\"http://localhost:8080\",\"authScheme\":\"none\",\"permissionMode\":\"closed\"}",
    );
}

test "share sends optional fields when set" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created",
        \\{"frontendProxyEndpoints":[],"shareToken":"shr-5678"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    const request = zrok.ShareRequest.init("zid-1234", .private, .proxy, "http://localhost:8080")
        .withBasicAuth(&.{.{ .username = "user", .password = "pass" }})
        .withAccessGrants(&.{"dev@example.com"});
    var share = try t.client.share().share(allocator, request);
    defer share.deinit();
    try std.testing.expectEqualStrings("shr-5678", share.value.shareToken);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"envZId\":\"zid-1234\",\"shareMode\":\"private\",\"backendMode\":\"proxy\",\"target\":\"http://localhost:8080\",\"authScheme\":\"basic\",\"basicAuthUsers\":[{\"username\":\"user\",\"password\":\"pass\"}],\"permissionMode\":\"closed\",\"accessGrants\":[\"dev@example.com\"]}",
    );
}

test "share with oauth sets the scheme and provider" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created",
        \\{"frontendProxyEndpoints":["https://share.example.com"],"shareToken":"shr-oauth"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    const request = zrok.ShareRequest.init("zid-1234", .public, .proxy, "http://localhost:8080")
        .withOauth("github", &.{"example.com"}, "24h")
        .withOpenPermission();
    var share = try t.client.share().share(allocator, request);
    defer share.deinit();
    try std.testing.expectEqualStrings("shr-oauth", share.value.shareToken);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"envZId\":\"zid-1234\",\"shareMode\":\"public\",\"backendMode\":\"proxy\",\"target\":\"http://localhost:8080\",\"authScheme\":\"oauth\",\"oauthProvider\":\"github\",\"oauthEmailDomains\":[\"example.com\"],\"oauthRefreshInterval\":\"24h\",\"permissionMode\":\"open\"}",
    );
}

test "access creates a private frontend" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created",
        \\{"frontendToken":"fe-1234","backendMode":"proxy"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var access = try t.client.share().access(allocator, .{
        .envZId = "zid-1234",
        .shareToken = "shr-1234",
        .bindAddress = "127.0.0.1:9191",
    });
    defer access.deinit();
    try std.testing.expectEqualStrings("fe-1234", access.value.frontendToken);
    try std.testing.expectEqualStrings("proxy", access.value.backendMode);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/access HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"envZId\":\"zid-1234\",\"shareToken\":\"shr-1234\",\"bindAddress\":\"127.0.0.1:9191\"}",
    );
}

test "unshare sends delete with body" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try t.client.share().unshare(allocator, .{
        .envZId = "zid-1234",
        .shareToken = "shr-1234",
    });

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "DELETE /api/v2/unshare HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"envZId\":\"zid-1234\",\"shareToken\":\"shr-1234\"}",
    );
}

test "update share updates access grants" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try t.client.share().updateShare(allocator, .{
        .shareToken = "shr-1234",
        .addAccessGrants = &.{"dev@example.com"},
        .removeAccessGrants = &.{"other@example.com"},
    });

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "PATCH /api/v2/share HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"shareToken\":\"shr-1234\",\"addAccessGrants\":[\"dev@example.com\"],\"removeAccessGrants\":[\"other@example.com\"]}",
    );
}

test "listAllNames decodes the collection" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK",
        \\[{"namespaceToken":"ns-1","namespaceName":"team","name":"demo","shareToken":"shr-1234","reserved":true,"createdAt":1764900000}]
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var names = try t.client.share().listAllNames(allocator);
    defer names.deinit();
    try std.testing.expectEqual(@as(usize, 1), names.value.len);
    try std.testing.expectEqualStrings("demo", names.value[0].name);
    try std.testing.expectEqualStrings("team", names.value[0].namespaceName);
    try std.testing.expect(names.value[0].reserved);
}

test "createShareName sends namespace and name" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try t.client.share().createShareName(allocator, .{
        .namespaceToken = "ns-1",
        .name = "demo",
    });

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/share/name HTTP/1.1");
    try mock.expectRequestContains(recorded, 0, "{\"namespaceToken\":\"ns-1\",\"name\":\"demo\"}");
}

test "enable sends the body and decodes the response" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created",
        \\{"identity":"zid-1234","cfg":"{\"ztAPI\": \"https://ziti.example.com\"}"}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var enabled = try t.client.environment().enable(allocator, .{
        .description = "web-1",
        .host = "worker-a",
    });
    defer enabled.deinit();
    try std.testing.expectEqualStrings("zid-1234", enabled.value.identity);
    try std.testing.expect(std.mem.startsWith(u8, enabled.value.cfg, "{"));

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/enable HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"description\":\"web-1\",\"host\":\"worker-a\"}",
    );
}

test "disable sends the identity" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try t.client.environment().disable(allocator, "zid-1234");

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/disable HTTP/1.1");
    try mock.expectRequestContains(recorded, 0, "{\"identity\":\"zid-1234\"}");
}

test "invite sends the optional token" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "201 Created", "");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    try t.client.account().invite(allocator, .{
        .email = "dev@example.com",
        .inviteToken = "tok-1",
    });

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/invite HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"email\":\"dev@example.com\",\"inviteToken\":\"tok-1\"}",
    );
}

test "register returns the account token" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "{\"accountToken\":\"fresh-token\"}");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var registered = try t.client.account().register(allocator, .{
        .registerToken = "reg-1",
        .password = "new-secret",
    });
    defer registered.deinit();
    try std.testing.expectEqualStrings("fresh-token", registered.value.accountToken);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/register HTTP/1.1");
    try mock.expectRequestContains(
        recorded,
        0,
        "{\"registerToken\":\"reg-1\",\"password\":\"new-secret\"}",
    );
}

test "verify returns the token email" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "{\"email\":\"dev@example.com\"}");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var verified = try t.client.account().verify(allocator, "reg-1");
    defer verified.deinit();
    try std.testing.expectEqualStrings("dev@example.com", verified.value.email);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "POST /api/v2/verify HTTP/1.1");
    try mock.expectRequestContains(recorded, 0, "{\"registerToken\":\"reg-1\"}");
}

test "version inventory returns the controller version" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK", "{\"controllerVersion\":\"v2.0.11 [d8e5316d]\"}");
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var version = try t.client.metadata().versionInventory(allocator);
    defer version.deinit();
    try std.testing.expectEqualStrings("v2.0.11 [d8e5316d]", version.value.controllerVersion);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "GET /api/v2/versions HTTP/1.1");
}

test "share metrics pass the duration" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK",
        \\{"scope":"share","id":"shr-1234","period":86400.0,"samples":[{"rx":1.5,"tx":2.5,"timestamp":1764900000.0}]}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var metrics = try t.client.metadata().getShareMetrics(allocator, "shr-1234", "24h");
    defer metrics.deinit();
    try std.testing.expectEqualStrings("share", metrics.value.scope);
    try std.testing.expectEqual(@as(f64, 86400), metrics.value.period);
    try std.testing.expectEqual(@as(usize, 1), metrics.value.samples.len);
    try std.testing.expectEqual(@as(f64, 2.5), metrics.value.samples[0].tx);

    const recorded = t.server.recorded();
    try mock.expectRequestContains(recorded, 0, "GET /api/v2/metrics/share/shr-1234?duration=24h HTTP/1.1");
}

test "overview decodes environments, frontends, shares and names" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    const response = try mock.jsonResponse(allocator, "200 OK",
        \\{
        \\  "accountLimited": false,
        \\  "environments": [
        \\    {
        \\      "environment": {
        \\        "description": "web-1", "host": "worker-a", "address": "10.0.0.1",
        \\        "zId": "zid-1234", "remoteAgent": false,
        \\        "activity": [{"rx": 1024.0, "tx": 512.0}],
        \\        "createdAt": 1764900000, "updatedAt": 1764900100
        \\      },
        \\      "frontends": [
        \\        {
        \\          "id": 1, "frontendToken": "fe-1234", "shareToken": "shr-1234",
        \\          "backendMode": "proxy", "bindAddress": "127.0.0.1:9191", "description": "",
        \\          "zId": "zid-1234", "createdAt": 1764900000, "updatedAt": 1764900100
        \\        }
        \\      ],
        \\      "shares": [
        \\        {
        \\          "shareToken": "shr-1234", "zId": "zshr-1234", "envZId": "zid-1234",
        \\          "shareMode": "public", "backendMode": "proxy",
        \\          "frontendEndpoints": ["https://share.example.com"],
        \\          "target": "http://localhost:8080", "activity": [], "limited": false,
        \\          "createdAt": 1764900000, "updatedAt": 1764900100
        \\        }
        \\      ]
        \\    }
        \\  ],
        \\  "namespaces": [{"namespaceToken": "ns-1", "name": "team", "description": ""}],
        \\  "names": [
        \\    {
        \\      "namespaceToken": "ns-1", "namespaceName": "team", "name": "demo",
        \\      "shareToken": "shr-1234", "reserved": true, "createdAt": 1764900000
        \\    }
        \\  ]
        \\}
    );
    defer allocator.free(response);

    var t = try testClient(allocator, io, response);
    defer t.server.stop();
    defer t.client.deinit();

    var overview = try t.client.metadata().overview(allocator);
    defer overview.deinit();
    try std.testing.expect(!overview.value.accountLimited);
    try std.testing.expectEqual(@as(usize, 1), overview.value.environments.len);
    const env = overview.value.environments[0];
    try std.testing.expectEqualStrings("zid-1234", env.environment.zId);
    try std.testing.expectEqual(@as(f64, 1024), env.environment.activity[0].rx);
    try std.testing.expectEqualStrings("fe-1234", env.frontends[0].frontendToken);
    try std.testing.expectEqualStrings("shr-1234", env.shares[0].shareToken);
    try std.testing.expectEqualStrings("zid-1234", env.shares[0].envZId);
    try std.testing.expectEqualStrings("https://share.example.com", env.shares[0].frontendEndpoints[0]);
    try std.testing.expectEqualStrings("team", overview.value.namespaces[0].name);
    try std.testing.expectEqualStrings("demo", overview.value.names[0].name);
}
