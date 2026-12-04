(() => {
  const maxImageBytes = 5 * 1024 * 1024;
  const imageTypes = new Set(["image/jpeg", "image/png", "image/webp"]);
  const assetBase = new URL("clothify-ai/", document.baseURI);
  const groups = [
    ["Pantalon", [6, 7]], ["Short", [10]], ["Haut", [4, 8, 9, 13, 14]],
    ["Veste", [0, 1, 2, 5, 12]], ["Robe", [3]], ["Jupe", [11]],
  ];
  let runtime;
  let session;
  let inferenceQueue = Promise.resolve();

  function loadRuntime() {
    runtime ??= new Promise((resolve, reject) => {
      const script = document.createElement("script");
      script.src = new URL("ort/ort.min.js", assetBase).href;
      script.onload = () => resolve(window.ort);
      script.onerror = () => {
        script.remove();
        reject(new Error("ONNX Runtime Web could not load."));
      };
      document.head.appendChild(script);
    }).catch((error) => {
      runtime = undefined;
      throw error;
    });
    return runtime;
  }

  function loadSession(ort) {
    if (!session) {
      ort.env.wasm.wasmPaths = new URL("ort/", assetBase).href;
      ort.env.wasm.numThreads = 1;
      session = ort.InferenceSession.create(new URL("model.onnx", assetBase).href,
        {executionProviders: ["wasm"]}).catch((error) => {
        session = undefined;
        throw error;
      });
    }
    return session;
  }

  async function pixelsFromImage(bytes, mimeType) {
    const bitmap = await createImageBitmap(new Blob([bytes], {type: mimeType}));
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = 224;
    const context = canvas.getContext("2d", {willReadFrequently: true});
    try {
      context.imageSmoothingEnabled = true;
      context.imageSmoothingQuality = "low";
      context.drawImage(bitmap, 0, 0, 224, 224);
    } finally {
      bitmap.close();
    }
    const rgba = context.getImageData(0, 0, 224, 224).data;
    const plane = 224 * 224;
    const input = new Float32Array(3 * plane);
    for (let pixel = 0; pixel < plane; pixel++) {
      for (let channel = 0; channel < 3; channel++) {
        input[channel * plane + pixel] = 2 * rgba[pixel * 4 + channel] / 255 - 1;
      }
    }
    return input;
  }

  window.clothifyPickImage = () => new Promise((resolve, reject) => {
    const input = document.createElement("input");
    input.type = "file";
    input.accept = ".jpg,.jpeg,.png,.webp";
    input.hidden = true;
    const complete = (callback, value) => {
      input.remove();
      callback(value);
    };
    input.addEventListener("cancel", () => complete(resolve, null), {once: true});
    input.addEventListener("change", async () => {
      const file = input.files[0];
      if (!file) {
        complete(resolve, null);
        return;
      }
      try {
        if (!imageTypes.has(file.type) || !file.size || file.size > maxImageBytes) {
          throw new Error("Unsupported image type or size.");
        }
        const bitmap = await createImageBitmap(file);
        bitmap.close();
        complete(resolve, {bytes: await file.arrayBuffer(), mimeType: file.type});
      } catch (error) {
        complete(reject, error);
      }
    }, {once: true});
    document.body.appendChild(input);
    input.click();
  });

  window.clothifyClassifyImage = (bytes, mimeType) => {
    const operation = inferenceQueue.then(async () => {
      const ort = await loadRuntime();
      const instance = await loadSession(ort);
      const values = await pixelsFromImage(bytes, mimeType);
      const tensor = new ort.Tensor("float32", values, [1, 3, 224, 224]);
      let output;
      try {
        ({logits: output} = await instance.run({pixel_values: tensor}));
        const logits = output.data;
        if (logits.length !== 15 || !logits.every(Number.isFinite)) {
          throw new Error("Invalid model output.");
        }
        const max = Math.max(...logits);
        const weight = logits.map((value) => Math.exp(value - max));
        let category;
        let best = -Infinity;
        for (const [label, indices] of groups) {
          const score = indices.reduce((total, index) => total + weight[index], 0);
          if (score > best) {
            category = label;
            best = score;
          }
        }
        return category;
      } finally {
        output?.dispose();
        tensor.dispose();
      }
    });
    inferenceQueue = operation.catch(() => {});
    return operation;
  };
})();
