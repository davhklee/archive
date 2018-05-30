get_service_paths master
set master_service_path [lindex [get_service_paths master] 1]
open_service master $master_service_path

