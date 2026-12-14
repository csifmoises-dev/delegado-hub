// web/ocr/ocr_web.js: OCR en el navegador (Tesseract.js, lectura en escala de grises)
(function () {
  var base = new URL('ocr/', document.baseURI).href;
  var worker = null, loading = null, chain = Promise.resolve();

  function loadScript(src) {
    return new Promise(function (res, rej) {
      var s = document.createElement('script');
      s.src = src; s.onload = res;
      s.onerror = function () { rej(new Error('No carga ' + src)); };
      document.head.appendChild(s);
    });
  }

  async function getWorker() {
    if (worker) return worker;
    if (!loading) {
      loading = (async function () {
        if (!window.Tesseract) await loadScript(base + 'lib/tesseract.min.js');
        var w = await Tesseract.createWorker('spa', 1, {
          workerPath: base + 'lib/worker.min.js',
          corePath: base + 'lib/core',
          langPath: base + 'lang',
          gzip: true
        });
        await w.setParameters({ tessedit_pageseg_mode: '3' });
        worker = w;
        return w;
      })();
    }
    try { return await loading; } catch (e) { loading = null; throw e; }
  }

  function loadImg(bytes) {
    return new Promise(function (res, rej) {
      var i = new Image();
      i.onload = function () { res(i); };
      i.onerror = function () { rej(new Error('Imagen no valida')); };
      i.src = URL.createObjectURL(new Blob([bytes]));
    });
  }

  function toGray(img) {
    var s = Math.min(3, Math.max(1, 2400 / img.naturalWidth));
    var c = document.createElement('canvas');
    c.width = Math.round(img.naturalWidth * s);
    c.height = Math.round(img.naturalHeight * s);
    var x = c.getContext('2d');
    x.imageSmoothingQuality = 'high';
    x.drawImage(img, 0, 0, c.width, c.height);
    var d = x.getImageData(0, 0, c.width, c.height), p = d.data;
    var g = new Uint8Array(p.length / 4), mn = 255, mx = 0, i, j;
    for (i = 0, j = 0; i < p.length; i += 4, j++) {
      var v = Math.round(0.299 * p[i] + 0.587 * p[i + 1] + 0.114 * p[i + 2]);
      g[j] = v; if (v < mn) mn = v; if (v > mx) mx = v;
    }
    var r = Math.max(1, mx - mn);
    for (i = 0, j = 0; i < p.length; i += 4, j++) {
      var u = Math.round((g[j] - mn) * 255 / r);
      p[i] = p[i + 1] = p[i + 2] = u;
    }
    x.putImageData(d, 0, 0);
    return c;
  }

  async function run(bytes) {
    var w = await getWorker();
    var img = await loadImg(bytes);
    var r = await w.recognize(toGray(img));
    return (r.data.text || '').replace(/\s+/g, ' ').trim();
  }

  // Una lectura cada vez (el worker es unico).
  window.csifOcrRead = function (bytes) {
    var p = chain.then(function () { return run(bytes); });
    chain = p.catch(function () {});
    return p;
  };
})();