Sample custom application traces (ChampSim format)
=================================================

These are the custom traces our covert channel actually feeds to the POPET
simulator. They are what the scripts in ../ normally generate on the fly and then
delete after decoding; we keep two representative ones here so the submission has
the generated traces alongside their source.

  channel_real.champsim.gz   291776 records   <- from channel_real.c  / channel_real.s
                                                 (real upstream Hermes config:
                                                  features 5,8,9,11,16, threshold -17)
  channel_clean.champsim.gz  146516 records   <- from channel_clean.c / channel_clean.s
                                                 (reduced config: features 5,11, threshold +1)

How each was made (same pipeline every script uses):
  gcc -O0 -no-pie channel_real.c -o ch
  setarch $(uname -m) -R $PIN -t champsim_tracer.so -o ch.raw -- ./ch   # PIN records the loads
  python3 ../../tools/trim_trace.py ch.raw channel_real.champsim.gz     # drop libc startup, gzip

Replay one through the POPET model (prints [PERC_LOG] probe latencies):
  BIN=../../../../bin/glc-perceptron-no-no-no-no-lru-1core-1ch
  n=$(( $(zcat channel_real.champsim.gz | wc -c) / 64 ))
  $BIN --config=../../../../config/hermes_base.ini \
       --config=../../../../config/ocp_hermes.ini \
       --warmup_instructions=0 --simulation_instructions=$n \
       -traces channel_real.champsim.gz > sim.log
  python3 ../decode.py sim.log            # fast probe (<250 cyc) = bit 1, slow = bit 0

The full 128-bit leak uses 11 such traces (one per frame, 5x repetition); regenerate
the whole set any time with ../leak.sh. Source for those frames: ../leak128/frame_*.c.
