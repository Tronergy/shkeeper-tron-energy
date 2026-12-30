ARG BASE=vsyshost/tron-shkeeper:2.0.0
FROM ${BASE}

COPY energy_rental.py /app/app/energy_rental.py
COPY energy-rental.patch /tmp/energy-rental.patch

# Fails the build, instead of the payouts, if the patch doesn't fit the version
RUN cd /app \
    && git apply --check /tmp/energy-rental.patch \
    && git apply /tmp/energy-rental.patch \
    && grep -q ENERGY_RENTAL_API_KEY app/config.py \
    && python -m compileall -q app \
    && rm /tmp/energy-rental.patch
