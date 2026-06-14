fx_version 'cerulean'
game 'gta5'

author 'TATITUPTECH'
description 'tatitup_tablet'
version '1.0.0'
lua54 'yes'

client_script 'client.lua'
server_script 'server.lua'

ui_page 'html/tablet.html'

files {
    'html/tablet.html',
    'html/index.html',
    'html/home/**/*',
    'html/app/**/*',
}

data_file 'DLC_ITYP_REQUEST' 'stream/m25_2_prop_m25_2_interiors.ytyp'

escrow_ignore {
    'stream/**/*.ytd',
	'stream/**/*.ycd',
	'stream/**/*.ytyp',
}
