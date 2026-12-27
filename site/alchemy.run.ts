import * as Alchemy from "alchemy";
import * as Cloudflare from "@alchemy.run/cloudflare";
import * as Effect from "effect/Effect";

export default Alchemy.Stack(
  "myaku-site",
  {
    providers: Cloudflare.providers(),
    state: Cloudflare.state(),
  },
  Effect.gen(function* () {
    const stage = yield* Alchemy.Stage;
    const isProd = stage === "prod";

    const site = yield* Cloudflare.Worker("Site", {
      name: isProd ? "myaku-site" : `myaku-site-${stage}`,
      main: "./src/index.ts",
      compatibility: {
        date: "2026-12-27",
        flags: ["nodejs_compat"],
      },
      assets: {
        directory: "./public",
        runWorkerFirst: [
          "/media/*.mp4",
          "/media/styles/*.mp4",
          "/media/features/*.mp4",
          "/media/demos/*.mp4",
        ],
      },
      observability: {
        enabled: true,
        logs: {
          enabled: true,
          headSamplingRate: 1,
          invocationLogs: true,
        },
        traces: {
          enabled: true,
          headSamplingRate: 0.05,
        },
      },
      domain: isProd ? "myaku.kevinmok.com" : undefined,
    });

    return {
      url: site.url,
    };
  }),
);
