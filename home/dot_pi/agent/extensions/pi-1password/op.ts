import { execFile } from "node:child_process";

export interface SecretLocation {
	vault: string;
	item: string;
	field: string;
}

export function secretReference(secret: SecretLocation): string {
	return `op://${secret.vault}/${secret.item}/${secret.field}`;
}

export type SecretReader = typeof readSecret;

export function isRecord(value: unknown): value is Record<string, unknown> {
	return typeof value === "object" && value !== null && !Array.isArray(value);
}

const OP_TIMEOUT_MS = 30000;

export function formatOpError(args: readonly string[], error: unknown, signal?: AbortSignal): Error {
	const command = args.slice(0, 2).join(" ");
	if (signal?.aborted || (isRecord(error) && error.name === "AbortError")) {
		return new Error(`1Password ${command} was aborted`);
	}
	if (isRecord(error) && error.code === "ENOENT") {
		return new Error("1Password CLI (op) was not found in PATH");
	}
	if (isRecord(error) && error.killed === true) {
		return new Error(`1Password ${command} timed out after ${OP_TIMEOUT_MS / 1000}s`);
	}
	return new Error(`1Password ${command} failed; check op authentication and vault permissions`);
}

// Never attach child-process errors: they can contain captured secret output.
export function runOp(args: string[], signal?: AbortSignal): Promise<string> {
	return new Promise((resolve, reject) => {
		execFile("op", args, { encoding: "utf8", timeout: OP_TIMEOUT_MS, maxBuffer: 1024 * 1024, signal }, (error, stdout) => {
			if (error) reject(formatOpError(args, error, signal));
			else resolve(stdout);
		});
	});
}

export async function readSecret(reference: string, signal?: AbortSignal): Promise<string> {
	const secret = (await runOp(["read", reference], signal)).trim();
	if (!secret) throw new Error("1Password returned an empty credential");
	return secret;
}
