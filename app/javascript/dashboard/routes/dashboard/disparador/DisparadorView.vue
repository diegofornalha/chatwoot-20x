<script setup>
import { computed, ref, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';

const disparadorFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do Disparador - diretamente para o domínio externo HTTPS
const disparadorUrl = computed(() => {
  return 'https://disparador.agentesintegrados.com/connect';
});

const { t } = useI18n();

const handleLoad = () => {
  isLoading.value = false;
  hasError.value = false;
};

const handleError = () => {
  isLoading.value = false;
  hasError.value = true;
};

onMounted(() => {
  setTimeout(() => {
    if (isLoading.value) {
      hasError.value = true;
      isLoading.value = false;
    }
  }, 10000);
});
</script>

<template>
  <div class="w-full h-full">
    <!-- Loading state -->
    <div
      v-if="isLoading"
      class="flex items-center justify-center w-full h-full"
    >
      <div class="flex flex-col items-center gap-4">
        <div class="animate-spin i-lucide-loader-circle size-8 text-woot-500" />
        <p class="text-n-slate-11">{{ t('disparador.loading') }}</p>
      </div>
    </div>

    <!-- Error state -->
    <div v-if="hasError" class="flex items-center justify-center w-full h-full">
      <div class="flex flex-col items-center gap-4 p-6 text-center">
        <div class="i-lucide-alert-circle size-12 text-red-500" />
        <h3 class="text-lg font-semibold text-n-slate-12">
          {{ t('disparador.loadErrorTitle') }}
        </h3>
        <p class="text-n-slate-11">
          {{ t('disparador.loadErrorDescription') }}
        </p>
        <a
          href="https://disparador.agentesintegrados.com/connect"
          target="_blank"
          rel="noopener noreferrer"
          class="px-4 py-2 bg-woot-500 text-white rounded-md hover:bg-woot-600"
        >
          {{ t('disparador.openInNewTab') }}
        </a>
      </div>
    </div>

    <!-- Iframe do Disparador -->
    <iframe
      v-show="!isLoading && !hasError"
      ref="disparadorFrame"
      :src="disparadorUrl"
      class="w-full h-full border-0"
      allow="fullscreen; clipboard-read; clipboard-write"
      sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
      @load="handleLoad"
      @error="handleError"
    />
  </div>
</template>
