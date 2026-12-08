// Internal wallet export, not a UZ API. Decode only server-returned 512² studio PNGs.
const { PNG } = require('pngjs');
const jpeg = require('jpeg-js');
function makePrint(uri) {
    const prefix='data:image/png;base64,';
    if (typeof uri!=='string'||uri.length>1800000||!uri.startsWith(prefix)) return null;
    const b=Buffer.from(uri.slice(prefix.length),'base64');
    if(b.length<33||b.readUInt32BE(16)!==512||b.readUInt32BE(20)!==512)return null;
    const {data}=PNG.sync.read(b), size=384, frame=Buffer.alloc(size*size*4);
    for(let y=0;y<size;y++)for(let x=0;x<size;x++){
        const sx=(x+.5)*512/size-.5,sy=(y+.5)*512/size-.5,ix=Math.floor(sx),iy=Math.floor(sy);
        const dst=(y*size+x)*4,bg=232-18*y/(size-1);
        for(let c=0;c<3;c++){
            let sum=0;
            for(let j=0;j<=1;j++)for(let i=0;i<=1;i++){
                const k=((iy+j)*512+ix+i)*4,a=data[k+3]/255;
                sum+=(a*data[k+c]+(1-a)*bg)*(i?sx-ix:1-sx+ix)*(j?sy-iy:1-sy+iy);
            }
            frame[dst+c]=Math.round(sum);
        }frame[dst+3]=255;
    }
    const image={data:frame,width:size,height:size};
    for(const quality of [88,74,58]){const file=jpeg.encode(image,quality).data;if(file.length<=52000)return 'data:image/jpeg;base64,'+file.toString('base64');}
    return null;
}
global.exports('studioPrint',makePrint);

// Only accept the baseline 192-square JPEG from our headshot encoder. Re-encode
// before archiving: metadata and trailing data are not stored or sent to readers.
global.exports('headPrint',uri=>{
 if(typeof uri!=='string'||uri.length>48000||!/^data:image\/jpeg;base64,[A-Za-z0-9+/=]+$/.test(uri))return null;
 try{const img=jpeg.decode(Buffer.from(uri.slice(23),'base64'),{maxResolutionInMP:.05,maxMemoryUsageInMB:8,tolerantDecoding:false});
 if(img.width!==192||img.height!==192)return null;return 'data:image/jpeg;base64,'+jpeg.encode(img,78).data.toString('base64')}catch{return null}
});
