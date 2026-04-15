# use "database -open waves -vcd" for vcd file
# choose where to write the database
set dumpdir "."
set dbname  "waves"
#
file delete -force ${dumpdir}/${dbname}.shm
database -open ${dumpdir}/${dbname} -shm -default
# all signals probed
probe -create -all -depth all -packed 1m -unpacked 1m -database ${dumpdir}/${dbname}
# specific signals probed
#for sim speed up
#run 1700us
run
exit
