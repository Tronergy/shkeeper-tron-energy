# SHKeeper: rent TRON energy instead of burning TRX

[Русский](README.ru.md)

A free module for the self-hosted crypto gateway [SHKeeper](https://github.com/vsys-host/shkeeper.io). It makes USDT (TRC-20) sweeps and payouts cheaper: SHKeeper rents energy for one hour right before the transfer, and nothing has to be staked.

| One USDT transfer | SHKeeper burns | With rented energy |
|---|---|---|
| Recipient holds USDT | 64,285 energy, 6.43 TRX | 1.06 to 2.13 TRX (hourly prices, 23 to 30 December 2026) |
| Recipient holds no USDT | 130,285 energy, 13.03 TRX | about twice that |

[Price right now](https://tronergy.io/price), or as JSON: `curl https://apiv2.tronergy.io/api/relayer_tron/public/rate`. Bandwidth and the activation of a new address cost the same either way.

SHKeeper can also use energy from your own staked TRX (`ENERGY_DELEGATION_MODE`). If you have a large enough stake, use that: this module does nothing in that mode.

This is an independent module by [Tronergy](https://tronergy.io), the service that rents out the energy. It isn't made or reviewed by the SHKeeper team.

## Install

You need SHKeeper from its Helm chart with `tron-shkeeper` 2.0.0, and an API key from [dash.tronergy.io](https://dash.tronergy.io) with some TRX on its balance. That balance pays for the orders and can't be withdrawn, so start with a small amount.

1. On the k3s server, build the image and give it to k3s:

   ```bash
   git clone https://github.com/Tronergy/shkeeper-tron-energy.git
   cd shkeeper-tron-energy
   docker build -t local/tron-shkeeper:2.0.0-energy .
   docker save local/tron-shkeeper:2.0.0-energy | k3s ctr images import -
   ```

2. Add this to your `values.yaml`:

   ```yaml
   tron_shkeeper:
     image: local/tron-shkeeper:2.0.0-energy
     extraEnv:
       ENERGY_RENTAL_API_KEY: "omk_..."
   ```

3. Apply it: `helm upgrade -f values.yaml shkeeper vsys-host/shkeeper`

Without the key SHKeeper works exactly as before. To remove the module, delete these lines and run step 3 again. The database isn't changed.

## If Tronergy is down

The transfer goes out as before and burns TRX. Keep the usual TRX on the fee-deposit account for this.

- Renting happens before the USDT transfer is built. The module never sends, repeats or cancels a transfer, so it can't lose or double a payout.
- SHKeeper counts on the energy only when its own node shows it on the account. It waits 40 seconds at most for the order. After such a wait it burns TRX for 5 minutes before it tries to rent again.
- An unclear answer is repeated with the same order key, so the energy isn't bought twice.
- If burning is cheaper at that moment, or the price can't be locked, it burns.
- Energy that arrives too late is paid for as well, on top of the burned TRX. It stays on the account for an hour.

## Settings

| Variable | Default | |
|---|---|---|
| `ENERGY_RENTAL_API_KEY` | not set | Turns the module on |
| `ENERGY_RENTAL_API_URL` | `https://apiv2.tronergy.io/api` | Rental API |
| `ENERGY_RENTAL_TIMEOUT` | `40` | Seconds to wait for the energy |
| `ENERGY_RENTAL_BANDWIDTH_TOPUP` | `0.4` | TRX for a one-time address without free bandwidth |

Keep the key on the server. Tronergy never sees your private keys: it gets the address and the amount of energy.

## What is tested

The [tests](tests/test_energy_rental.py) run in the code of tron-shkeeper 2.0.0 and inside the built image, on every change. A local server refuses, hangs, fails or cuts the answer off at each step, and every payout must still be sent exactly once. The energy estimate was compared with mainnet, read-only. No paid mainnet order has been made through this module yet, so watch your first sweep in the log: `kubectl -n shkeeper logs deploy/tron-shkeeper --all-containers | grep -i rent`. It has not been installed on a running SHKeeper server yet, so try it with a small amount first.

Questions and errors: [issues](https://github.com/Tronergy/shkeeper-tron-energy/issues).

The module's own files are under the MIT licence. SHKeeper's code isn't included: the image is built from the official one, and the patch quotes only the lines around the changes.
