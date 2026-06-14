const fs = require('fs');
const { execSync } = require('child_process');

try {
    const content = fs.readFileSync('html/home/index.html', 'utf8');
    const scriptRegex = /<script.*?>([\s\S]*?)<\/script>/g;
    let match;
    let count = 0;
    while ((match = scriptRegex.exec(content)) !== null) {
        const code = match[1];
        if (code.trim().length === 0) continue;
        fs.writeFileSync('temp_check.js', code);
        count++;
        try {
            execSync('node -c temp_check.js', { stdio: 'pipe' });
            console.log('Script block ' + count + ': OK');
        } catch (e) {
            console.error('Syntax error found in script block ' + count);
            console.error(e.stderr ? e.stderr.toString() : e.message);
        }
    }
    console.log('Checked ' + count + ' script blocks in index.html.');
    if (fs.existsSync('temp_check.js')) fs.unlinkSync('temp_check.js');
} catch(e) {
    console.error(e);
}
