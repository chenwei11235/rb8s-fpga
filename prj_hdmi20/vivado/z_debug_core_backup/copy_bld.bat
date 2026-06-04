@echo off

set project_name=nio_hdmi20
set top_file_name=nio_top
set dst_dir_name=debug_core_folder

:create the directories
md %dst_dir_name%
md %dst_dir_name%\%project_name%.hw

: copy a directory including all the sub-directories
xcopy ..\%project_name%.hw\* %dst_dir_name%\%project_name%.hw /s

: copy other files
copy ..\%project_name%.runs\impl_1\debug_nets.ltx %dst_dir_name%
copy ..\%project_name%.runs\impl_1\%top_file_name%.bit %dst_dir_name%
copy ..\..\..\src_common\constrs\target_xdc.xdc %dst_dir_name%

