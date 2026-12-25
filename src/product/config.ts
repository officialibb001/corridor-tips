import { CorridorTipsca4bAbi, CorridorTipsca4bAddress } from "../contracts";
import { chain } from "../lib/chain";
import { toHex } from "viem";
import type { Action, Field, Snapshot } from "./types";
import { amount, integer, text, walletAddress } from "./types";

export const address = CorridorTipsca4bAddress[chain.id];
export const abi = CorridorTipsca4bAbi;
export const display = {
  "note": "The revision crew’s publisher can collect tips. Your note and wallet appear on the public wall.",
  "empty": "The wall is empty. Leave the first thank-you after class.",
  "ledger": "Thank-you wall",
  "actionTitle": "Leave a tip",
  "metricLabels": [
    "Tips received",
    "Thank-yous"
  ],
  "units": [
    "gd",
    "count"
  ],
  "rowUnit": "gd",
  "mark": "✳"
};
export function actions(data: Snapshot, account: string): Action[] {
  const result: Action[] = [{ button: "Send tip", done: "Tip sent", method: "leaveTip",
    fields: [{ key: "amount", label: "Amount (G$)", kind: "amount", example: "100" }, { key: "message", label: "Thank-you note", kind: "text", example: "Thanks for the past questions!" }],
    args: (v) => [amount(v.amount), text(v.message)], spend: (v) => amount(v.amount) }];
  if (data.metrics[3] && data.metrics[2]) result.push({ button: "Collect tips", done: "Tips collected", method: "collectTips" });
  return result;
}
