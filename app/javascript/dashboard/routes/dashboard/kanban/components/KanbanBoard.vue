<script setup>
import { ref, computed, onMounted } from 'vue';
import { useStore } from 'vuex';
import { useI18n } from 'vue-i18n';

const store = useStore();
const { t } = useI18n();

const loading = ref(true);
const error = ref(null);
const attributes = ref([]);
const selectedAttribute = ref(null);
const contacts = ref([]);

// Computed para organizar contatos em colunas
const columnData = computed(() => {
  if (!selectedAttribute.value) return {};

  const cols = {};
  const attrKey = selectedAttribute.value.attribute_key;

  // Inicializar colunas com valores do atributo
  selectedAttribute.value.attribute_values.forEach(value => {
    cols[value] = [];
  });

  // Adicionar coluna não definido
  cols[t('kanban.unset')] = [];

  // Distribuir contatos nas colunas
  contacts.value.forEach(contact => {
    const attrValue = contact.custom_attributes?.[attrKey];
    if (attrValue && cols[attrValue]) {
      cols[attrValue].push(contact);
    } else {
      cols[t('kanban.unset')].push(contact);
    }
  });

  return cols;
});

// Carregar dados iniciais
const loadData = async () => {
  try {
    loading.value = true;
    error.value = null;

    // 1. Buscar atributos customizados
    await store.dispatch('attributes/get');
    const allAttributes = store.getters['attributes/getAttributes'];

    const listAttrs = allAttributes.filter(
      attr =>
        attr.attribute_model === 'contact_attribute' &&
        attr.attribute_display_type === 1 // list type
    );

    attributes.value = listAttrs;

    // Selecionar primeiro atributo ou o que começa com kbw_
    const defaultAttr =
      listAttrs.find(a => a.attribute_key.startsWith('kbw_')) || listAttrs[0];
    selectedAttribute.value = defaultAttr;

    // 2. Buscar contatos
    await store.dispatch('contacts/get', { page: 1 });
    const contactsData = store.getters['contacts/getContacts'];
    contacts.value = contactsData;

    loading.value = false;
  } catch (err) {
    error.value = err.message;
    loading.value = false;
  }
};

// Atualizar atributo do contato
const updateContact = async (contactId, newValue) => {
  const contact = contacts.value.find(c => c.id === contactId);
  if (!contact) return;

  const updatedAttributes = { ...contact.custom_attributes };

  if (newValue === t('kanban.unset')) {
    delete updatedAttributes[selectedAttribute.value.attribute_key];
  } else {
    updatedAttributes[selectedAttribute.value.attribute_key] = newValue;
  }

  await store.dispatch('contacts/update', {
    id: contactId,
    custom_attributes: updatedAttributes,
  });

  // Atualizar localmente
  contact.custom_attributes = updatedAttributes;
};

// Drag and drop handler
const onDragStart = (event, contactId, fromColumn) => {
  event.dataTransfer.effectAllowed = 'move';
  event.dataTransfer.setData('contactId', contactId);
  event.dataTransfer.setData('fromColumn', fromColumn);
};

const onDrop = async (event, toColumn) => {
  event.preventDefault();
  const contactId = parseInt(event.dataTransfer.getData('contactId'), 10);
  const fromColumn = event.dataTransfer.getData('fromColumn');

  if (fromColumn === toColumn) return;

  try {
    await updateContact(contactId, toColumn);
  } catch (err) {
    error.value = `${t('kanban.moveError')}: ${err.message}`;
  }
};

const onDragOver = event => {
  event.preventDefault();
  event.dataTransfer.dropEffect = 'move';
};

onMounted(() => {
  loadData();
});
</script>

<template>
  <div class="w-full h-full p-6 bg-n-solid-1 overflow-auto">
    <!-- Loading -->
    <div v-if="loading" class="flex items-center justify-center h-full">
      <div class="flex flex-col items-center gap-4">
        <div
          class="animate-spin i-lucide-loader-circle size-12 text-woot-500"
        />
        <p class="text-n-slate-11">{{ t('kanban.loading') }}</p>
      </div>
    </div>

    <!-- Error -->
    <div v-else-if="error" class="flex items-center justify-center h-full">
      <div class="flex flex-col items-center gap-4 p-6 text-center">
        <div class="i-lucide-alert-circle size-12 text-red-500" />
        <h3 class="text-lg font-semibold text-n-slate-12">
          {{ t('kanban.error') }}
        </h3>
        <p class="text-n-slate-11">{{ error }}</p>
      </div>
    </div>

    <!-- Kanban Board -->
    <div v-else class="flex flex-col h-full gap-4">
      <!-- Header -->
      <div
        class="flex items-center justify-between bg-white dark:bg-slate-800 p-4 rounded-lg shadow"
      >
        <h1 class="text-2xl font-bold text-n-slate-12">
          {{ t('kanban.title') }}
        </h1>

        <!-- Seletor de atributo (se houver mais de 1) -->
        <select
          v-if="attributes.length > 1"
          v-model="selectedAttribute"
          class="px-3 py-2 border border-n-weak rounded-md focus:ring-2 focus:ring-woot-500"
        >
          <option v-for="attr in attributes" :key="attr.id" :value="attr">
            {{ attr.attribute_display_name }}
          </option>
        </select>
      </div>

      <!-- Board -->
      <div class="flex gap-4 overflow-x-auto pb-4">
        <div
          v-for="(columnContacts, columnName) in columnData"
          :key="columnName"
          class="flex-shrink-0 w-80 bg-n-solid-2 rounded-lg p-4"
          @dragover="onDragOver"
          @drop="onDrop($event, columnName)"
        >
          <!-- Column Header -->
          <div
            class="flex items-center justify-between mb-4 pb-3 border-b border-n-weak"
          >
            <h3 class="text-base font-semibold text-n-slate-12">
              {{ columnName }}
            </h3>
            <span
              class="px-2 py-1 bg-n-alpha-2 text-n-slate-11 rounded-full text-xs font-medium"
            >
              {{ columnContacts.length }}
            </span>
          </div>

          <!-- Cards -->
          <div
            class="flex flex-col gap-3 max-h-[calc(100vh-300px)] overflow-y-auto"
          >
            <div
              v-for="contact in columnContacts"
              :key="contact.id"
              draggable="true"
              class="bg-white dark:bg-slate-700 p-4 rounded-lg shadow-sm hover:shadow-md cursor-move transition-shadow"
              @dragstart="onDragStart($event, contact.id, columnName)"
            >
              <h4 class="font-semibold text-n-slate-12 mb-1">
                {{ contact.name || t('kanban.noName') }}
              </h4>
              <p v-if="contact.email" class="text-sm text-n-slate-11 mb-2">
                {{ contact.email }}
              </p>
              <p v-if="contact.phone_number" class="text-xs text-n-slate-10">
                {{ contact.phone_number }}
              </p>
            </div>

            <div
              v-if="columnContacts.length === 0"
              class="text-center text-n-slate-10 py-8"
            >
              {{ t('kanban.noContacts') }}
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>
